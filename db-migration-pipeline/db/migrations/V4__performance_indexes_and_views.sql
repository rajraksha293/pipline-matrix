-- =============================================================
-- V4__performance_indexes_and_views.sql
-- Composite indexes, DB views, stored functions, analyst role
-- =============================================================

-- ── Composite indexes for common query patterns ────────────

-- Orders filtered by user + status (most common WHERE clause)
CREATE INDEX idx_orders_user_status ON orders(user_id, status);

-- Order items join pattern
CREATE INDEX idx_order_items_product_order ON order_items(product_id, order_id);

-- Active products by category (partial index — skips deleted rows)
CREATE INDEX idx_products_category_active ON products(category)
    WHERE deleted_at IS NULL;

-- Page views time-series query (path + recency)
CREATE INDEX idx_page_views_path_time ON page_views(path, created_at DESC);

-- Login failure audit: only failed attempts
CREATE INDEX idx_login_attempts_failures ON login_attempts(username, attempted_at)
    WHERE success = FALSE;

-- ── Views ──────────────────────────────────────────────────

-- Active products (excludes soft-deleted)
CREATE OR REPLACE VIEW v_active_products AS
SELECT
    p.id, p.name, p.description, p.price, p.stock,
    p.category, p.sku, p.created_at, p.updated_at
FROM products p
WHERE p.deleted_at IS NULL;

-- Order summary with user info and item count
CREATE OR REPLACE VIEW v_order_summary AS
SELECT
    o.id,
    o.status,
    o.total,
    o.created_at,
    o.shipping_address,
    o.tracking_number,
    u.username,
    u.email,
    COUNT(oi.id)::INT AS item_count
FROM orders o
JOIN users u ON u.id = o.user_id
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, u.username, u.email;

-- User activity summary (LTV, order count, page views)
CREATE OR REPLACE VIEW v_user_activity AS
SELECT
    u.id,
    u.username,
    u.email,
    u.is_active,
    COUNT(DISTINCT o.id)::INT           AS total_orders,
    COALESCE(SUM(o.total), 0)           AS lifetime_value,
    COUNT(DISTINCT pv.id)::INT          AS page_views,
    MAX(o.created_at)                   AS last_order_at,
    MIN(o.created_at)                   AS first_order_at
FROM users u
LEFT JOIN orders o  ON o.user_id = u.id AND o.status != 'cancelled'
LEFT JOIN page_views pv ON pv.user_id = u.id
GROUP BY u.id;

-- Product performance (revenue + view conversion)
CREATE OR REPLACE VIEW v_product_performance AS
SELECT
    p.id,
    p.name,
    p.category,
    p.price,
    p.stock,
    COALESCE(SUM(oi.quantity), 0)::INT           AS units_sold,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_revenue,
    COUNT(DISTINCT pv.id)::INT                    AS total_views,
    COUNT(DISTINCT oi.order_id)::INT              AS orders_count
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.id
LEFT JOIN product_views pv ON pv.product_id = p.id
WHERE p.deleted_at IS NULL
GROUP BY p.id;

-- ── Function: refresh daily sales summary ─────────────────
CREATE OR REPLACE FUNCTION refresh_daily_sales_summary(
    p_date DATE DEFAULT CURRENT_DATE - 1
)
RETURNS VOID AS $$
BEGIN
    INSERT INTO daily_sales_summary (
        summary_date, total_orders, total_revenue,
        avg_order_value, new_users, updated_at
    )
    SELECT
        p_date,
        COUNT(o.id)::INT,
        COALESCE(SUM(o.total), 0),
        COALESCE(AVG(o.total), 0),
        (SELECT COUNT(*) FROM users WHERE DATE(created_at) = p_date)::INT,
        NOW()
    FROM orders o
    WHERE DATE(o.created_at) = p_date
      AND o.status != 'cancelled'
    ON CONFLICT (summary_date)
    DO UPDATE SET
        total_orders    = EXCLUDED.total_orders,
        total_revenue   = EXCLUDED.total_revenue,
        avg_order_value = EXCLUDED.avg_order_value,
        new_users       = EXCLUDED.new_users,
        updated_at      = NOW();
END;
$$ LANGUAGE plpgsql;

-- ── DB-level analyst role (read-only) ─────────────────────
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'analyst_role') THEN
        CREATE ROLE analyst_role;
    END IF;
END $$;

GRANT SELECT ON
    v_active_products,
    v_order_summary,
    v_user_activity,
    v_product_performance,
    daily_sales_summary,
    migration_audit
TO analyst_role;

-- Audit log entry
INSERT INTO migration_audit (event, details)
VALUES ('V4_performance_indexes_views_applied',
        '{"indexes": 5, "views": ["v_active_products","v_order_summary","v_user_activity","v_product_performance"], "functions": ["refresh_daily_sales_summary"]}');
