#!/usr/bin/env bash
# =============================================================
# validate.sh — Validates DB schema integrity after migrations
# Run: ./scripts/validate.sh
# Exit code: 0 = all checks passed, 1 = one or more failed
# =============================================================
set -euo pipefail

DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:-appdb}"
DB_USER="${DB_USER:-devops}"
export PGPASSWORD="${DB_PASSWORD:-devops123}"

PSQL="psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -t -A"

PASS=0
FAIL=0

ok()   { echo "  ✓ $*"; ((PASS++)) || true; }
fail() { echo "  ✗ $*"; ((FAIL++)) || true; }
section() { echo; echo "── $* ──────────────────────────────────────────"; }

# ── Helper: check table exists ────────────────────────────
table_exists() {
    local t="$1"
    local count
    count=$($PSQL -c \
        "SELECT COUNT(*) FROM information_schema.tables
         WHERE table_schema='public' AND table_name='$t';")
    [[ "$count" -eq 1 ]]
}

# ── Helper: check column exists ───────────────────────────
column_exists() {
    local t="$1" c="$2"
    local count
    count=$($PSQL -c \
        "SELECT COUNT(*) FROM information_schema.columns
         WHERE table_schema='public' AND table_name='$t' AND column_name='$c';")
    [[ "$count" -eq 1 ]]
}

# ── Helper: check index exists ────────────────────────────
index_exists() {
    local i="$1"
    local count
    count=$($PSQL -c \
        "SELECT COUNT(*) FROM pg_indexes
         WHERE schemaname='public' AND indexname='$i';")
    [[ "$count" -eq 1 ]]
}

# ── Helper: check view exists ─────────────────────────────
view_exists() {
    local v="$1"
    local count
    count=$($PSQL -c \
        "SELECT COUNT(*) FROM information_schema.views
         WHERE table_schema='public' AND table_name='$v';")
    [[ "$count" -eq 1 ]]
}

echo "============================================================"
echo " DB Migration Validation — $(date '+%Y-%m-%d %H:%M:%S')"
echo " Target: $DB_USER@$DB_HOST:$DB_PORT/$DB_NAME"
echo "============================================================"

# ── V1 checks ────────────────────────────────────────────
section "V1 — Core Tables"
for t in users products orders order_items migration_audit; do
    table_exists "$t" && ok "Table '$t' exists" || fail "Table '$t' MISSING"
done

section "V1 — Core Columns"
column_exists users     is_active   && ok "users.is_active" || fail "users.is_active MISSING"
column_exists products  price       && ok "products.price"  || fail "products.price MISSING"
column_exists orders    status      && ok "orders.status"   || fail "orders.status MISSING"
column_exists order_items quantity  && ok "order_items.quantity" || fail "order_items.quantity MISSING"

section "V1 — Indexes"
for i in idx_users_email idx_users_username idx_orders_user_id idx_orders_status \
          idx_order_items_order_id idx_order_items_product_id; do
    index_exists "$i" && ok "Index '$i'" || fail "Index '$i' MISSING"
done

# ── V2 checks ─────────────────────────────────────────────
section "V2 — Analytics Tables"
for t in page_views product_views daily_sales_summary tags product_tags; do
    table_exists "$t" && ok "Table '$t' exists" || fail "Table '$t' MISSING"
done

section "V2 — Analytics Indexes"
for i in idx_page_views_user_id idx_page_views_path idx_page_views_created_at \
          idx_product_views_product_id idx_product_views_created_at; do
    index_exists "$i" && ok "Index '$i'" || fail "Index '$i' MISSING"
done

# ── V3 checks ─────────────────────────────────────────────
section "V3 — Roles & Profile Tables"
for t in roles user_roles user_profiles login_attempts; do
    table_exists "$t" && ok "Table '$t' exists" || fail "Table '$t' MISSING"
done

section "V3 — Altered Columns"
column_exists products deleted_at       && ok "products.deleted_at"       || fail "products.deleted_at MISSING"
column_exists products sku              && ok "products.sku"               || fail "products.sku MISSING"
column_exists orders   shipping_address && ok "orders.shipping_address"    || fail "orders.shipping_address MISSING"
column_exists orders   tracking_number  && ok "orders.tracking_number"     || fail "orders.tracking_number MISSING"

section "V3 — Role Data"
ROLE_COUNT=$($PSQL -c "SELECT COUNT(*) FROM roles;")
[[ "$ROLE_COUNT" -ge 4 ]] && ok "Roles populated ($ROLE_COUNT rows)" || fail "Roles empty or missing"

# ── V4 checks ─────────────────────────────────────────────
section "V4 — Views"
for v in v_active_products v_order_summary v_user_activity v_product_performance; do
    view_exists "$v" && ok "View '$v'" || fail "View '$v' MISSING"
done

section "V4 — Performance Indexes"
for i in idx_orders_user_status idx_order_items_product_order \
          idx_products_category_active idx_page_views_path_time \
          idx_login_attempts_failures; do
    index_exists "$i" && ok "Index '$i'" || fail "Index '$i' MISSING"
done

section "V4 — Functions"
FN_COUNT=$($PSQL -c \
    "SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
     WHERE n.nspname='public' AND p.proname='refresh_daily_sales_summary';")
[[ "$FN_COUNT" -ge 1 ]] && ok "Function refresh_daily_sales_summary exists" \
                        || fail "Function refresh_daily_sales_summary MISSING"

# ── Flyway history ────────────────────────────────────────
section "Flyway Schema History"
APPLIED=$($PSQL -c \
    "SELECT COUNT(*) FROM flyway_schema_history WHERE success=true;" 2>/dev/null || echo "0")
FAILED=$($PSQL -c \
    "SELECT COUNT(*) FROM flyway_schema_history WHERE success=false;" 2>/dev/null || echo "0")
[[ "$APPLIED" -ge 4 ]] && ok "$APPLIED migrations applied successfully" \
                       || fail "Only $APPLIED migrations found (expected ≥ 4)"
[[ "$FAILED" -eq 0 ]]  && ok "No failed migrations" \
                       || fail "$FAILED failed migration(s) in history"

# ── Audit log ─────────────────────────────────────────────
section "Migration Audit Log"
AUDIT_COUNT=$($PSQL -c "SELECT COUNT(*) FROM migration_audit;")
[[ "$AUDIT_COUNT" -ge 4 ]] && ok "$AUDIT_COUNT audit entries found" \
                           || fail "Audit log has only $AUDIT_COUNT entries (expected ≥ 4)"

# ── Summary ───────────────────────────────────────────────
echo
echo "============================================================"
echo " RESULTS: $PASS passed, $FAIL failed"
echo "============================================================"

if [[ "$FAIL" -gt 0 ]]; then
    echo " ✗  Validation FAILED — fix the issues above"
    exit 1
else
    echo " ✓  All validations PASSED"
    exit 0
fi
