-- =============================================================
-- V3__add_user_profile_and_roles.sql
-- Adds user roles, profiles, and security features
-- =============================================================

-- ── Roles ─────────────────────────────────────────────────
CREATE TABLE roles (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO roles (name, description) VALUES
    ('admin',     'Full system access'),
    ('manager',   'Can manage products and orders'),
    ('customer',  'Standard customer account'),
    ('analyst',   'Read-only analytics access');

-- ── User roles junction ───────────────────────────────────
CREATE TABLE user_roles (
    user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id    INT  NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    granted_by UUID REFERENCES users(id),
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, role_id)
);

-- ── User profile (extend users without altering the core table) ──
CREATE TABLE user_profiles (
    user_id       UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    bio           TEXT,
    avatar_url    VARCHAR(500),
    phone         VARCHAR(20),
    date_of_birth DATE,
    country       VARCHAR(2),    -- ISO 3166-1 alpha-2
    preferences   JSONB NOT NULL DEFAULT '{}',
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── Login attempts (security audit) ──────────────────────
CREATE TABLE login_attempts (
    id          BIGSERIAL PRIMARY KEY,
    username    VARCHAR(255) NOT NULL,
    ip_hash     VARCHAR(64),
    success     BOOLEAN NOT NULL,
    failure_reason VARCHAR(100),
    attempted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_login_attempts_username ON login_attempts(username);
CREATE INDEX idx_login_attempts_at       ON login_attempts(attempted_at);

-- ── Add soft-delete to products ───────────────────────────
ALTER TABLE products
    ADD COLUMN deleted_at TIMESTAMPTZ,
    ADD COLUMN sku VARCHAR(100) UNIQUE;

CREATE INDEX idx_products_sku        ON products(sku) WHERE sku IS NOT NULL;
CREATE INDEX idx_products_deleted_at ON products(deleted_at) WHERE deleted_at IS NOT NULL;

-- ── Add shipping address to orders ────────────────────────
ALTER TABLE orders
    ADD COLUMN shipping_address JSONB,
    ADD COLUMN tracking_number  VARCHAR(100);

-- Audit log entry
INSERT INTO migration_audit (event, details)
VALUES ('V3_user_roles_profile_applied',
        '{"tables": ["roles","user_roles","user_profiles","login_attempts"], "altered": ["products","orders"]}');