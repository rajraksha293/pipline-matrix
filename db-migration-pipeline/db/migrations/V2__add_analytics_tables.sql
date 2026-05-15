-- =============================================================
-- V2__add_analytics_tables.sql
-- Adds analytics and event-tracking tables
-- =============================================================

-- ── Page view events ──────────────────────────────────────
CREATE TABLE page_views (
    id          BIGSERIAL   PRIMARY KEY,
    user_id     UUID        REFERENCES users(id) ON DELETE SET NULL,
    path        VARCHAR(500) NOT NULL,
    referrer    VARCHAR(500),
    user_agent  TEXT,
    ip_hash     VARCHAR(64),   -- hashed for privacy
    duration_ms INT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_page_views_user_id    ON page_views(user_id);
CREATE INDEX idx_page_views_path       ON page_views(path);
CREATE INDEX idx_page_views_created_at ON page_views(created_at);

-- ── Product view events ───────────────────────────────────
CREATE TABLE product_views (
    id          BIGSERIAL PRIMARY KEY,
    product_id  UUID        NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    user_id     UUID        REFERENCES users(id) ON DELETE SET NULL,
    source      VARCHAR(50),   -- e.g. 'search', 'recommendation', 'direct'
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_product_views_product_id ON product_views(product_id);
CREATE INDEX idx_product_views_created_at ON product_views(created_at);

-- ── Daily sales summary (materialised-style snapshot) ─────
CREATE TABLE daily_sales_summary (
    summary_date DATE        NOT NULL,
    total_orders INT         NOT NULL DEFAULT 0,
    total_revenue NUMERIC(12,2) NOT NULL DEFAULT 0,
    avg_order_value NUMERIC(10,2),
    new_users    INT         NOT NULL DEFAULT 0,
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (summary_date)
);

-- ── Tags for products ─────────────────────────────────────
CREATE TABLE tags (
    id    SERIAL PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE product_tags (
    product_id UUID    NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    tag_id     INT     NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    PRIMARY KEY (product_id, tag_id)
);

-- Audit log entry
INSERT INTO migration_audit (event, details)
VALUES ('V2_analytics_tables_applied',
        '{"tables": ["page_views","product_views","daily_sales_summary","tags","product_tags"]}');