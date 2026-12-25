-- 01_load_checks.sql: verifies row counts, review data, and column types after import
USE olistLogistics;
GO

-- 1. Reviews table (trimmed to review_id, order_id, review_score before import)
-- Expected: 99,224 rows, 98,673 distinct orders (some orders have 2 reviews), scores 1 to 5
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT order_id) AS distinct_orders,
       MIN(review_score) AS min_score,
       MAX(review_score) AS max_score
FROM dbo.olist_order_reviews_clean;

-- 2. Row counts for every imported table
-- Expected: orders 99,441 | customers 99,441 | order_items 112,650 | sellers 3,095
--           products 32,951 | payments 103,886 | reviews 99,224
SELECT 'orders' AS tbl, COUNT(*) AS n FROM dbo.olist_orders_dataset
UNION ALL SELECT 'customers',   COUNT(*) FROM dbo.olist_customers_dataset
UNION ALL SELECT 'order_items', COUNT(*) FROM dbo.olist_order_items_dataset
UNION ALL SELECT 'sellers',     COUNT(*) FROM dbo.olist_sellers_dataset
UNION ALL SELECT 'products',    COUNT(*) FROM dbo.olist_products_dataset
UNION ALL SELECT 'payments',    COUNT(*) FROM dbo.olist_order_payments_dataset
UNION ALL SELECT 'reviews',     COUNT(*) FROM dbo.olist_order_reviews_clean;

-- 3. Column types on the orders table
-- Expected: the five order_* timestamp columns are datetime2; approved_at,
-- delivered_carrier_date and delivered_customer_date allow nulls (undelivered orders)
SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'olist_orders_dataset';