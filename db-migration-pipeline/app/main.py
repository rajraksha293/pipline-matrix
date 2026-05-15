"""
Health API — db-migration-pipeline
Endpoints:
  GET /health          — liveness + DB connectivity check
  GET /migrations      — Flyway schema history
  GET /tables          — table row counts
  GET /metrics         — Prometheus-format text metrics
"""

import os
import time
import logging
import random
import uuid
from datetime import datetime
from typing import Optional

import psycopg2
import psycopg2.extras
from fastapi import FastAPI, HTTPException, Response
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# ── Logging ───────────────────────────────────────────────
logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger(__name__)

# ── Config from environment ───────────────────────────────
DB_CONFIG = {
    "host":     os.getenv("DB_HOST",     "localhost"),
    "port":     int(os.getenv("DB_PORT", "5432")),
    "dbname":   os.getenv("DB_NAME",     "appdb"),
    "user":     os.getenv("DB_USER",     "devops"),
    "password": os.getenv("DB_PASSWORD", "devops123"),
    "connect_timeout": 5,
}

# ── App ───────────────────────────────────────────────────
app = FastAPI(
    title="DB Migration Pipeline — Health API",
    version="1.0.0",
    description="Health checks and migration status for the local DB pipeline",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["*"],
)

# ── DB helper ─────────────────────────────────────────────
def get_conn():
    return psycopg2.connect(**DB_CONFIG)

def query(sql: str, params=None) -> list[dict]:
    with get_conn() as conn:
        with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute(sql, params)
            if sql.strip().upper().startswith("SELECT") or "RETURNING" in sql.strip().upper():
                return [dict(r) for r in cur.fetchall()]
            conn.commit()
            return []

# ── Models ────────────────────────────────────────────────
class HealthResponse(BaseModel):
    status: str               # "ok" | "degraded" | "down"
    db_connected: bool
    db_version: Optional[str]
    applied_migrations: int
    failed_migrations: int
    timestamp: str
    uptime_seconds: float

class MigrationRecord(BaseModel):
    installed_rank: int
    version: Optional[str]
    description: str
    type: str
    script: str
    checksum: Optional[int]
    success: bool
    installed_on: Optional[str]
    execution_time_ms: Optional[int]

class TableStat(BaseModel):
    table_name: str
    row_count: int
    disk_size: str

class SeedRequest(BaseModel):
    type: str   # "users", "products", "orders"
    count: int

# ── Startup time for uptime ───────────────────────────────
START_TIME = time.time()

# ── Routes ────────────────────────────────────────────────

@app.get("/", include_in_schema=False)
def root():
    return {"message": "DB Migration Pipeline Health API", "docs": "/docs"}

@app.post("/seed", tags=["seed"])
def seed_data(req: SeedRequest):
    """Inject mock data into the database."""
    try:
        inserted = 0
        with get_conn() as conn:
            with conn.cursor() as cur:
                if req.type == "users":
                    for _ in range(req.count):
                        uid = str(uuid.uuid4())
                        username = f"user_{uid[:8]}"
                        email = f"{username}@example.com"
                        cur.execute(
                            "INSERT INTO users (id, username, email, full_name) VALUES (%s, %s, %s, %s)",
                            (uid, username, email, f"Test User {uid[:4]}")
                        )
                        inserted += 1
                elif req.type == "products":
                    categories = ["Electronics", "Clothing", "Home", "Books", "Toys"]
                    for _ in range(req.count):
                        uid = str(uuid.uuid4())
                        name = f"Product {uid[:8]}"
                        price = round(random.uniform(5.0, 500.0), 2)
                        stock = random.randint(10, 1000)
                        category = random.choice(categories)
                        cur.execute(
                            "INSERT INTO products (id, name, description, price, stock, category) VALUES (%s, %s, %s, %s, %s, %s)",
                            (uid, name, f"Description for {name}", price, stock, category)
                        )
                        inserted += 1
                elif req.type == "orders":
                    # Fetch some users and products first
                    cur.execute("SELECT id FROM users LIMIT 100")
                    users = [row[0] for row in cur.fetchall()]
                    if not users:
                        raise HTTPException(status_code=400, detail="No users exist to create orders.")
                    
                    cur.execute("SELECT id, price FROM products LIMIT 100")
                    products = cur.fetchall()
                    if not products:
                        raise HTTPException(status_code=400, detail="No products exist to create orders.")

                    statuses = ['pending', 'confirmed', 'shipped', 'delivered']
                    for _ in range(req.count):
                        order_id = str(uuid.uuid4())
                        user_id = random.choice(users)
                        status = random.choice(statuses)
                        
                        # create 1-3 order items
                        num_items = random.randint(1, 3)
                        total = 0
                        items_to_insert = []
                        for _ in range(num_items):
                            prod = random.choice(products)
                            qty = random.randint(1, 5)
                            price = prod[1]
                            total += (qty * price)
                            items_to_insert.append((str(uuid.uuid4()), order_id, prod[0], qty, price))
                        
                        cur.execute(
                            "INSERT INTO orders (id, user_id, status, total) VALUES (%s, %s, %s, %s)",
                            (order_id, user_id, status, total)
                        )
                        for item in items_to_insert:
                            cur.execute(
                                "INSERT INTO order_items (id, order_id, product_id, quantity, unit_price) VALUES (%s, %s, %s, %s, %s)",
                                item
                            )
                        inserted += 1
                else:
                    raise HTTPException(status_code=400, detail=f"Unknown seed type: {req.type}")
            conn.commit()
        return {"message": f"Successfully injected {inserted} {req.type}."}
    except Exception as exc:
        log.error("Seed error: %s", exc)
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/health", response_model=HealthResponse, tags=["health"])
def health_check():
    """
    Liveness + DB connectivity check.
    Returns 200 if DB is reachable, 503 otherwise.
    """
    ts = datetime.utcnow().isoformat() + "Z"
    uptime = round(time.time() - START_TIME, 2)

    try:
        rows = query("""
            SELECT version() AS ver,
                   (SELECT COUNT(*) FROM flyway_schema_history WHERE success = true)  AS applied,
                   (SELECT COUNT(*) FROM flyway_schema_history WHERE success = false) AS failed
        """)
        row = rows[0]
        status = "ok" if int(row["failed"]) == 0 else "degraded"
        return HealthResponse(
            status=status,
            db_connected=True,
            db_version=row["ver"],
            applied_migrations=int(row["applied"]),
            failed_migrations=int(row["failed"]),
            timestamp=ts,
            uptime_seconds=uptime,
        )
    except Exception as exc:
        log.error("Health check DB error: %s", exc)
        raise HTTPException(status_code=503, detail={
            "status": "down",
            "db_connected": False,
            "db_version": None,
            "applied_migrations": 0,
            "failed_migrations": 0,
            "timestamp": ts,
            "uptime_seconds": uptime,
            "error": str(exc),
        })


@app.get("/migrations", response_model=list[MigrationRecord], tags=["migrations"])
def get_migrations():
    """Return full Flyway schema history."""
    try:
        rows = query("""
            SELECT
                installed_rank,
                version,
                description,
                type,
                script,
                checksum,
                success,
                installed_on::TEXT AS installed_on,
                execution_time AS execution_time_ms
            FROM flyway_schema_history
            ORDER BY installed_rank
        """)
        return rows
    except Exception as exc:
        log.error("Migrations query failed: %s", exc)
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/tables", response_model=list[TableStat], tags=["schema"])
def get_table_stats():
    """Return row counts and sizes for all user tables."""
    try:
        rows = query("""
            SELECT
                t.table_name,
                COALESCE(s.n_live_tup, 0)            AS row_count,
                pg_size_pretty(pg_total_relation_size(
                    quote_ident(t.table_name)::regclass)) AS disk_size
            FROM information_schema.tables t
            LEFT JOIN pg_stat_user_tables s ON s.relname = t.table_name
            WHERE t.table_schema = 'public'
              AND t.table_type  = 'BASE TABLE'
            ORDER BY s.n_live_tup DESC NULLS LAST
        """)
        return rows
    except Exception as exc:
        log.error("Table stats query failed: %s", exc)
        raise HTTPException(status_code=500, detail=str(exc))


@app.get("/metrics", tags=["monitoring"])
def prometheus_metrics():
    """
    Prometheus text-format metrics endpoint.
    Scraped by prometheus.yml under job_name: health-api.
    """
    lines = []
    uptime = time.time() - START_TIME

    try:
        rows = query("""
            SELECT
                (SELECT COUNT(*) FROM flyway_schema_history WHERE success=true)  AS applied,
                (SELECT COUNT(*) FROM flyway_schema_history WHERE success=false) AS failed,
                (SELECT COUNT(*) FROM information_schema.tables
                 WHERE table_schema='public' AND table_type='BASE TABLE')         AS tables,
                (SELECT COUNT(*) FROM users)                                       AS users,
                (SELECT COUNT(*) FROM orders)                                      AS orders,
                (SELECT COUNT(*) FROM products WHERE deleted_at IS NULL)           AS products
        """)
        r = rows[0]

        lines += [
            "# HELP migration_applied_total Total successfully applied Flyway migrations",
            "# TYPE migration_applied_total gauge",
            f"migration_applied_total {r['applied']}",
            "# HELP migration_failed_total Total failed Flyway migrations",
            "# TYPE migration_failed_total gauge",
            f"migration_failed_total {r['failed']}",
            "# HELP db_tables_total Total user tables in public schema",
            "# TYPE db_tables_total gauge",
            f"db_tables_total {r['tables']}",
            "# HELP app_users_total Total registered users",
            "# TYPE app_users_total gauge",
            f"app_users_total {r['users']}",
            "# HELP app_orders_total Total orders",
            "# TYPE app_orders_total gauge",
            f"app_orders_total {r['orders']}",
            "# HELP app_products_active Active (non-deleted) products",
            "# TYPE app_products_active gauge",
            f"app_products_active {r['products']}",
            "# HELP health_api_up Health API liveness (1 = up)",
            "# TYPE health_api_up gauge",
            "health_api_up 1",
            "# HELP health_api_uptime_seconds Seconds since API start",
            "# TYPE health_api_uptime_seconds counter",
            f"health_api_uptime_seconds {uptime:.2f}",
        ]
    except Exception as exc:
        log.error("Metrics scrape error: %s", exc)
        lines += [
            "# HELP health_api_up Health API liveness (1 = up)",
            "# TYPE health_api_up gauge",
            "health_api_up 0",
        ]

    return Response(content="\n".join(lines) + "\n", media_type="text/plain; version=0.0.4")


# ── Run standalone ────────────────────────────────────────
if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=False)
