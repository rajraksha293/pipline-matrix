#!/usr/bin/env bash
# =============================================================
# rollback.sh — Emergency rollback to a previous migration version
# Usage: ./scripts/rollback.sh <target_version>
# Example: ./scripts/rollback.sh 2   → rolls back V4 and V3
# =============================================================
set -euo pipefail

TARGET_VERSION="${1:-}"
ROLLBACKS_DIR="${ROLLBACKS_DIR:-./db/rollbacks}"

DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:-appdb}"
DB_USER="${DB_USER:-devops}"
export PGPASSWORD="${DB_PASSWORD:-devops123}"

PSQL="psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME"

log()  { echo "[ROLLBACK]  $*"; }
ok()   { echo "[ROLLBACK] ✓  $*"; }
err()  { echo "[ROLLBACK] ✗  $*" >&2; exit 1; }
warn() { echo "[ROLLBACK] ⚠  $*"; }

# ── Validate input ────────────────────────────────────────
if [[ -z "$TARGET_VERSION" ]]; then
    echo "Usage: $0 <target_version>"
    echo "  target_version: integer — version number to roll BACK TO"
    echo "  e.g. '$0 2' rolls back V4 and V3, leaving V2 as current"
    exit 1
fi

if ! [[ "$TARGET_VERSION" =~ ^[0-9]+$ ]]; then
    err "target_version must be a positive integer"
fi

# ── Check current applied version ─────────────────────────
log "Fetching current Flyway version..."
CURRENT_VERSION=$($PSQL -t -c \
    "SELECT COALESCE(MAX(installed_rank),0) FROM flyway_schema_history WHERE success = true;" \
    2>/dev/null | tr -d ' ' || echo "0")

log "Current version: $CURRENT_VERSION → Target: $TARGET_VERSION"

if (( TARGET_VERSION >= CURRENT_VERSION )); then
    warn "Target ($TARGET_VERSION) >= Current ($CURRENT_VERSION). Nothing to roll back."
    exit 0
fi

# ── Safety confirmation ───────────────────────────────────
warn "This will execute rollback scripts R${CURRENT_VERSION}..R$((TARGET_VERSION+1)) in reverse order."
warn "DATA LOSS IS POSSIBLE. This cannot be undone automatically."
read -r -p "Type 'ROLLBACK' to confirm: " CONFIRM
[[ "$CONFIRM" == "ROLLBACK" ]] || { log "Aborted."; exit 1; }

# ── Execute rollbacks in reverse order ────────────────────
for (( v=CURRENT_VERSION; v>TARGET_VERSION; v-- )); do
    SCRIPT="$ROLLBACKS_DIR/R${v}__rollback.sql"
    if [[ ! -f "$SCRIPT" ]]; then
        err "Rollback script not found: $SCRIPT"
    fi
    log "Executing $SCRIPT..."
    $PSQL -f "$SCRIPT" && ok "R${v} rollback applied"
done

# ── Repair Flyway history ─────────────────────────────────
log "Repairing Flyway schema history..."
docker compose run --rm flyway repair 2>/dev/null \
    || warn "Could not run 'flyway repair' — update flyway_schema_history manually if needed"

ok "Rollback complete. Database is now at version $TARGET_VERSION"

# ── Verify ────────────────────────────────────────────────
log "Post-rollback table check..."
$PSQL -c "\dt" | grep -v "^$" | tail -20
