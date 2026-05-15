-- R4__rollback.sql
REVOKE SELECT ON v_active_products, v_order_summary, v_user_activity, v_product_performance, daily_sales_summary, migration_audit FROM analyst_role;
DROP ROLE IF EXISTS analyst_role;
DROP FUNCTION IF EXISTS refresh_daily_sales_summary;
DROP VIEW IF EXISTS v_product_performance;
DROP VIEW IF EXISTS v_user_activity;
DROP VIEW IF EXISTS v_order_summary;
DROP VIEW IF EXISTS v_active_products;

DROP INDEX IF EXISTS idx_login_attempts_failures;
DROP INDEX IF EXISTS idx_page_views_path_time;
DROP INDEX IF EXISTS idx_products_category_active;
DROP INDEX IF EXISTS idx_order_items_product_order;
DROP INDEX IF EXISTS idx_orders_user_status;