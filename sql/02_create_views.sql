-- 02_create_views.sql: views used by the Power BI report
-- "Late" = delivered on a later calendar date than the promised date.
-- Same-day deliveries count as on time.
USE olistLogistics;
GO

CREATE OR ALTER VIEW dbo.vw_order_delivery AS
WITH item_totals AS (
    SELECT order_id,
           SUM(price)         AS items_total,
           SUM(freight_value) AS freight_total
    FROM dbo.olist_order_items_dataset
    GROUP BY order_id
),
order_reviews AS (
    SELECT order_id, AVG(CAST(review_score AS float)) AS review_score
    FROM dbo.olist_order_reviews_clean
    GROUP BY order_id
)
SELECT o.order_id,
       c.customer_state,
       CAST(o.order_purchase_timestamp AS date) AS purchase_date,
       DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
       DATEDIFF(day, o.order_estimated_delivery_date, o.order_delivered_customer_date) AS days_vs_estimate,
       CASE WHEN DATEDIFF(day, o.order_estimated_delivery_date, o.order_delivered_customer_date) > 0
            THEN 1 ELSE 0 END AS is_late,
       t.items_total,
       t.freight_total,
       t.freight_total / NULLIF(t.items_total, 0) AS freight_pct_of_order,
       r.review_score
FROM dbo.olist_orders_dataset o
JOIN dbo.olist_customers_dataset c ON c.customer_id = o.customer_id
JOIN item_totals t ON t.order_id = o.order_id
LEFT JOIN order_reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;
GO

CREATE OR ALTER VIEW dbo.vw_lane_orders AS
SELECT DISTINCT
       s.seller_state,
       c.customer_state,
       o.order_id,
       CASE WHEN DATEDIFF(day, o.order_estimated_delivery_date, o.order_delivered_customer_date) > 0
            THEN 1 ELSE 0 END AS is_late,
       DATEDIFF(day, o.order_purchase_timestamp, o.order_estimated_delivery_date)     AS promised_days,
       DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date)     AS actual_days,
       DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_carrier_date)      AS seller_handling_days,
       DATEDIFF(day, o.order_delivered_carrier_date, o.order_delivered_customer_date) AS carrier_transit_days
FROM dbo.olist_order_items_dataset i
JOIN dbo.olist_orders_dataset    o ON o.order_id    = i.order_id
JOIN dbo.olist_sellers_dataset   s ON s.seller_id   = i.seller_id
JOIN dbo.olist_customers_dataset c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;
GO

CREATE OR ALTER VIEW dbo.vw_lane_performance AS
SELECT seller_state,
       customer_state,
       seller_state + ' to ' + customer_state          AS lane,
       COUNT(*)                                        AS orders,
       SUM(is_late)                                    AS late_orders,
       AVG(CAST(is_late AS float))                     AS late_rate,
       AVG(CAST(promised_days AS float))               AS avg_promised_days,
       AVG(CAST(actual_days AS float))                 AS avg_actual_days,
       AVG(CAST(seller_handling_days AS float))        AS avg_seller_handling_days,
       AVG(CAST(carrier_transit_days AS float))        AS avg_carrier_transit_days,
       RANK() OVER (ORDER BY AVG(CAST(is_late AS float)) DESC) AS rate_rank,
       RANK() OVER (ORDER BY SUM(is_late) DESC)                AS volume_rank
FROM dbo.vw_lane_orders
GROUP BY seller_state, customer_state
HAVING COUNT(*) >= 100;
GO

CREATE OR ALTER VIEW dbo.vw_monthly_trend AS
WITH monthly AS (
    SELECT DATEFROMPARTS(YEAR(purchase_date), MONTH(purchase_date), 1) AS month_start,
           COUNT(*)                    AS orders,
           SUM(is_late)                AS late_orders,
           AVG(CAST(is_late AS float)) AS late_rate
    FROM dbo.vw_order_delivery
    GROUP BY DATEFROMPARTS(YEAR(purchase_date), MONTH(purchase_date), 1)
    HAVING COUNT(*) >= 500
)
SELECT month_start,
       orders,
       late_orders,
       late_rate,
       late_rate - LAG(late_rate) OVER (ORDER BY month_start) AS change_vs_prev_month,
       AVG(late_rate) OVER (ORDER BY month_start
                            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rolling_3mo_late_rate
FROM monthly;
GO