-- 03_analysis_queries.sql: analysis queries (all read from the views in 02_create_views.sql)
-- "Late" = delivered on a later calendar date than the promised date.
USE olistLogistics;
GO

-- Q0. Data quality check: effect of the late definition
-- Comparing full timestamps flags same-day deliveries (after midnight) as late.
-- Comparing calendar dates does not.
SELECT COUNT(*) AS delivered_orders,
       SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
                THEN 1 ELSE 0 END) AS late_by_timestamp,
       SUM(CASE WHEN DATEDIFF(day, o.order_estimated_delivery_date, o.order_delivered_customer_date) > 0
                THEN 1 ELSE 0 END) AS late_by_calendar_date
FROM dbo.olist_orders_dataset o
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;
-- Q1. Headline metrics
SELECT COUNT(*)                                                 AS delivered_orders,
       SUM(is_late)                                             AS late_orders,
       AVG(CAST(is_late AS float))                              AS late_rate,
       AVG(CAST(delivery_days AS float))                        AS avg_delivery_days,
       AVG(CAST(days_vs_estimate AS float))                     AS avg_days_vs_estimate,
       AVG(CASE WHEN is_late = 1 THEN CAST(days_vs_estimate AS float) END) AS avg_days_late,
       MAX(CASE WHEN is_late = 1 THEN days_vs_estimate END)     AS worst_days_late,
       AVG(CASE WHEN is_late = 0 THEN review_score END)         AS review_on_time,
       AVG(CASE WHEN is_late = 1 THEN review_score END)         AS review_late
FROM dbo.vw_order_delivery;

-- Q2. Late rate by destination state, with each state's share of all late orders
SELECT customer_state,
       COUNT(*)                    AS orders,
       SUM(is_late)                AS late_orders,
       AVG(CAST(is_late AS float)) AS late_rate,
       CAST(SUM(is_late) * 100.0 / SUM(SUM(is_late)) OVER () AS decimal(5,1)) AS pct_of_all_late
FROM dbo.vw_order_delivery
GROUP BY customer_state
ORDER BY late_orders DESC;

-- Q3. Which months drive the problem?
SELECT DATEFROMPARTS(YEAR(purchase_date), MONTH(purchase_date), 1) AS month_start,
       COUNT(*)                    AS orders,
       SUM(is_late)                AS late_orders,
       AVG(CAST(is_late AS float)) AS late_rate,
       CAST(SUM(is_late) * 100.0 / SUM(SUM(is_late)) OVER () AS decimal(5,1)) AS pct_of_all_late,
       CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS decimal(5,1))         AS pct_of_all_orders
FROM dbo.vw_order_delivery
GROUP BY DATEFROMPARTS(YEAR(purchase_date), MONTH(purchase_date), 1)
ORDER BY late_orders DESC;

-- Q4. Largest lanes by order volume
SELECT TOP 12 lane, orders, late_orders, late_rate, rate_rank, volume_rank
FROM dbo.vw_lane_performance
ORDER BY volume_rank;

-- Q5. Priority lanes: top 12 on both late rate and late-order count
SELECT lane, orders, late_orders, late_rate, rate_rank, volume_rank,
       avg_carrier_transit_days,
       SUM(orders)      OVER () AS priority_orders,
       SUM(late_orders) OVER () AS priority_late_orders
FROM dbo.vw_lane_performance
WHERE rate_rank <= 12 AND volume_rank <= 12
ORDER BY late_orders DESC;

-- Q6. Late rate into Rio de Janeiro, by seller state
SELECT seller_state,
       COUNT(*)                    AS orders,
       SUM(is_late)                AS late_orders,
       AVG(CAST(is_late AS float)) AS late_rate
FROM dbo.vw_lane_orders
WHERE customer_state = 'RJ'
GROUP BY seller_state
HAVING COUNT(*) >= 50
ORDER BY orders DESC;

-- Q7. Promised vs. actual days, and seller handling vs. carrier transit, selected lanes
SELECT lane, orders, avg_promised_days, avg_actual_days,
       avg_seller_handling_days, avg_carrier_transit_days
FROM dbo.vw_lane_performance
WHERE lane IN ('SP to SP', 'SP to MG', 'SP to RJ', 'SP to BA', 'RJ to RJ')
ORDER BY lane;

-- Q8. Monthly trend (feeds the Power BI line chart)
SELECT * FROM dbo.vw_monthly_trend ORDER BY month_start;