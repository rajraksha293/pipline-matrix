#!/usr/bin/env bash
# =============================================================
# seed.sh — Insert test/reference data after Flyway migrations
# Run: ./scripts/seed.sh [--reset]
# =============================================================
set -euo pipefail

# ── Config ────────────────────────────────────────────────
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:-appdb}"
DB_USER="${DB_USER:-devops}"
export PGPASSWORD="${DB_PASSWORD:-devops123}"

RESET=false
[[ "${1:-}" == "--reset" ]] && RESET=true

PSQL="psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME"

log()  { echo "[SEED]  $*"; }
info() { echo "[SEED] ℹ  $*"; }
ok()   { echo "[SEED] ✓  $*"; }
err()  { echo "[SEED] ✗  $*" >&2; exit 1; }

# ── Check connection ──────────────────────────────────────
log "Checking DB connection to $DB_HOST:$DB_PORT/$DB_NAME..."
$PSQL -c "SELECT 1" > /dev/null 2>&1 || err "Cannot connect to database"
ok "Connected"

# ── Optional reset ────────────────────────────────────────
if [[ "$RESET" == "true" ]]; then
    log "Resetting seed data (--reset flag)..."
    $PSQL <<'SQL'
TRUNCATE TABLE login_attempts, user_roles, user_profiles, product_tags, product_views,
               page_views, order_items, orders, products, users RESTART IDENTITY CASCADE;
DELETE FROM tags WHERE id > 0;
SQL
    ok "Seed data cleared"
fi

# ── Tags ──────────────────────────────────────────────────
log "Seeding tags..."
$PSQL <<'SQL'
INSERT INTO tags (name) VALUES
    ('featured'), ('sale'), ('new-arrival'), ('bestseller'),
    ('limited'), ('organic'), ('digital'), ('subscription')
ON CONFLICT (name) DO NOTHING;
SQL
ok "Tags seeded"

# ── Users ─────────────────────────────────────────────────
log "Seeding users..."
$PSQL <<'SQL'
INSERT INTO users (username, email, full_name, is_active) VALUES
    ('alice',   'alice@example.com',   'Alice Johnson',  TRUE),
    ('bob',     'bob@example.com',     'Bob Smith',      TRUE),
    ('carol',   'carol@example.com',   'Carol White',    TRUE),
    ('dave',    'dave@example.com',    'Dave Brown',     FALSE),
    ('eve',     'eve@example.com',     'Eve Davis',      TRUE),
    ('frank',   'frank@example.com',   'Frank Miller',   TRUE),
    ('grace',   'grace@example.com',   'Grace Wilson',   TRUE),
    ('henry',   'henry@example.com',   'Henry Moore',    TRUE),
    ('iris',    'iris@example.com',    'Iris Taylor',    TRUE),
    ('jack',    'jack@example.com',    'Jack Anderson',  TRUE)
ON CONFLICT (username) DO NOTHING;
SQL
ok "Users seeded"

# ── User profiles ─────────────────────────────────────────
log "Seeding user profiles..."
$PSQL <<'SQL'
INSERT INTO user_profiles (user_id, bio, country, preferences)
SELECT id, 'Seed user profile', 'IN', '{"theme": "light", "notifications": true}'
FROM users
ON CONFLICT (user_id) DO NOTHING;
SQL
ok "User profiles seeded"

# ── Assign roles ──────────────────────────────────────────
log "Assigning roles..."
$PSQL <<'SQL'
-- alice gets admin
INSERT INTO user_roles (user_id, role_id)
SELECT u.id, r.id FROM users u, roles r
WHERE u.username = 'alice' AND r.name = 'admin'
ON CONFLICT DO NOTHING;

-- bob gets manager
INSERT INTO user_roles (user_id, role_id)
SELECT u.id, r.id FROM users u, roles r
WHERE u.username = 'bob' AND r.name = 'manager'
ON CONFLICT DO NOTHING;

-- grace gets analyst
INSERT INTO user_roles (user_id, role_id)
SELECT u.id, r.id FROM users u, roles r
WHERE u.username = 'grace' AND r.name = 'analyst'
ON CONFLICT DO NOTHING;

-- everyone else gets customer
INSERT INTO user_roles (user_id, role_id)
SELECT u.id, r.id FROM users u, roles r
WHERE u.username IN ('carol','dave','eve','frank','henry','iris','jack')
  AND r.name = 'customer'
ON CONFLICT DO NOTHING;
SQL
ok "Roles assigned"

# ── Products ──────────────────────────────────────────────
log "Seeding products..."
$PSQL <<'SQL'
INSERT INTO products (name, description, price, stock, category, sku) VALUES
    ('Wireless Mouse',        'Ergonomic 2.4GHz wireless mouse',           899.00,  50, 'Electronics',  'ELEC-001'),
    ('Mechanical Keyboard',   'TKL mechanical keyboard, blue switches',    2499.00, 30, 'Electronics',  'ELEC-002'),
    ('USB-C Hub 7-in-1',      'Multiport adapter with HDMI, USB3, SD',     1299.00, 75, 'Electronics',  'ELEC-003'),
    ('Standing Desk Mat',     'Anti-fatigue mat 90x60cm',                   699.00, 40, 'Office',       'OFFC-001'),
    ('Notebook A5 Hardcover', 'Dot-grid notebook, 200 pages',               199.00, 200,'Stationery',   'STAT-001'),
    ('LED Desk Lamp',         'Dimmable LED with USB charging port',        999.00,  60, 'Electronics',  'ELEC-004'),
    ('Laptop Stand',          'Adjustable aluminium laptop stand',          1499.00, 25, 'Electronics',  'ELEC-005'),
    ('Cable Organiser Set',   'Pack of 12 reusable velcro cable ties',       99.00, 300, 'Office',      'OFFC-002'),
    ('Blue Light Glasses',    'Anti-glare computer glasses',                549.00,  80, 'Accessories',  'ACCS-001'),
    ('Webcam 1080p',          'Full HD webcam with built-in mic',           1899.00, 20, 'Electronics',  'ELEC-006'),
    ('Mousepad XL',           'Extended gaming mousepad 80x40cm',           349.00, 90, 'Accessories',  'ACCS-002'),
    ('Screen Cleaner Kit',    'Microfibre cloth + spray solution',           149.00, 150,'Office',       'OFFC-003')
ON CONFLICT (sku) DO NOTHING;
SQL
ok "Products seeded"

# ── Product tags ──────────────────────────────────────────
log "Tagging products..."
$PSQL <<'SQL'
INSERT INTO product_tags (product_id, tag_id)
SELECT p.id, t.id FROM products p, tags t
WHERE p.sku = 'ELEC-002' AND t.name = 'bestseller'
ON CONFLICT DO NOTHING;

INSERT INTO product_tags (product_id, tag_id)
SELECT p.id, t.id FROM products p, tags t
WHERE p.sku = 'ELEC-006' AND t.name = 'new-arrival'
ON CONFLICT DO NOTHING;

INSERT INTO product_tags (product_id, tag_id)
SELECT p.id, t.id FROM products p, tags t
WHERE p.sku IN ('ELEC-001','ELEC-003') AND t.name = 'featured'
ON CONFLICT DO NOTHING;

INSERT INTO product_tags (product_id, tag_id)
SELECT p.id, t.id FROM products p, tags t
WHERE p.sku IN ('STAT-001','OFFC-002','OFFC-003') AND t.name = 'sale'
ON CONFLICT DO NOTHING;
SQL
ok "Product tags applied"

# ── Orders ────────────────────────────────────────────────
log "Seeding sample orders..."
$PSQL <<'SQL'
DO $$
DECLARE
    v_alice   UUID; v_carol   UUID; v_eve     UUID;
    v_frank   UUID; v_henry   UUID; v_iris    UUID;
    v_mouse   UUID; v_kb      UUID; v_hub     UUID;
    v_lamp    UUID; v_stand   UUID; v_webcam  UUID;
    v_order1  UUID; v_order2  UUID; v_order3  UUID; v_order4 UUID;
BEGIN
    SELECT id INTO v_alice  FROM users WHERE username = 'alice';
    SELECT id INTO v_carol  FROM users WHERE username = 'carol';
    SELECT id INTO v_eve    FROM users WHERE username = 'eve';
    SELECT id INTO v_frank  FROM users WHERE username = 'frank';
    SELECT id INTO v_henry  FROM users WHERE username = 'henry';
    SELECT id INTO v_iris   FROM users WHERE username = 'iris';

    SELECT id INTO v_mouse  FROM products WHERE sku = 'ELEC-001';
    SELECT id INTO v_kb     FROM products WHERE sku = 'ELEC-002';
    SELECT id INTO v_hub    FROM products WHERE sku = 'ELEC-003';
    SELECT id INTO v_lamp   FROM products WHERE sku = 'ELEC-004';
    SELECT id INTO v_stand  FROM products WHERE sku = 'ELEC-005';
    SELECT id INTO v_webcam FROM products WHERE sku = 'ELEC-006';

    -- Order 1: alice buys keyboard + mouse (delivered)
    INSERT INTO orders (id, user_id, status, total, shipping_address)
    VALUES (uuid_generate_v4(), v_alice, 'delivered', 3398.00,
            '{"line1":"12 MG Road","city":"Bangalore","state":"KA","pin":"560001"}')
    RETURNING id INTO v_order1;
    INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
        (v_order1, v_kb,    1, 2499.00),
        (v_order1, v_mouse, 1,  899.00);

    -- Order 2: carol buys USB hub + lamp (shipped)
    INSERT INTO orders (id, user_id, status, total, shipping_address)
    VALUES (uuid_generate_v4(), v_carol, 'shipped', 2298.00,
            '{"line1":"45 Park St","city":"Chennai","state":"TN","pin":"600002"}')
    RETURNING id INTO v_order2;
    INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
        (v_order2, v_hub,  1, 1299.00),
        (v_order2, v_lamp, 1,  999.00);

    -- Order 3: eve buys laptop stand (confirmed)
    INSERT INTO orders (id, user_id, status, total, shipping_address)
    VALUES (uuid_generate_v4(), v_eve, 'confirmed', 1499.00,
            '{"line1":"7 Nehru Nagar","city":"Mumbai","state":"MH","pin":"400001"}')
    RETURNING id INTO v_order3;
    INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
        (v_order3, v_stand, 1, 1499.00);

    -- Order 4: henry buys webcam + hub (pending)
    INSERT INTO orders (id, user_id, status, total)
    VALUES (uuid_generate_v4(), v_henry, 'pending', 3198.00)
    RETURNING id INTO v_order4;
    INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
        (v_order4, v_webcam, 1, 1899.00),
        (v_order4, v_hub,    1, 1299.00);
END $$;
SQL
ok "Orders seeded"

# ── Daily summary ─────────────────────────────────────────
log "Refreshing daily sales summary..."
$PSQL -c "SELECT refresh_daily_sales_summary(CURRENT_DATE);" > /dev/null
ok "Daily summary refreshed"

# ── Final report ──────────────────────────────────────────
log "Seed complete. Summary:"
$PSQL <<'SQL'
SELECT
    (SELECT COUNT(*) FROM users)    AS users,
    (SELECT COUNT(*) FROM products) AS products,
    (SELECT COUNT(*) FROM orders)   AS orders,
    (SELECT COUNT(*) FROM tags)     AS tags;
SQL
