

-- 04_excel_views.sql
-- Aggregated views that feed the Excel lane promise-date calculator.
-- Run each statement on its own.

CREATE OR ALTER VIEW dbo.vw_excel_lane_summary AS
SELECT
    seller_state,
    customer_state,
    CONCAT(seller_state, ' to ', customer_state)  AS lane,
    COUNT(*)                                       AS orders,
    SUM(is_late)                                   AS late_orders,
    AVG(CAST(promised_days AS float))              AS avg_promised_days,
    AVG(CAST(actual_days AS float))                AS avg_actual_days,
    AVG(CAST(seller_handling_days AS float))       AS avg_seller_handling_days,
    AVG(CAST(carrier_transit_days AS float))       AS avg_carrier_transit_days
FROM dbo.vw_lane_orders
GROUP BY seller_state, customer_state
HAVING COUNT(*) >= 100;
GO

CREATE OR ALTER VIEW dbo.vw_excel_lane_distribution AS
WITH qualifying AS (
    SELECT seller_state, customer_state
    FROM dbo.vw_lane_orders
    GROUP BY seller_state, customer_state
    HAVING COUNT(*) >= 100
)
SELECT
    lo.seller_state,
    lo.customer_state,
    CONCAT(lo.seller_state, ' to ', lo.customer_state) AS lane,
    lo.actual_days,
    COUNT(*) AS orders
FROM dbo.vw_lane_orders lo
JOIN qualifying q
  ON q.seller_state = lo.seller_state AND q.customer_state = lo.customer_state
WHERE lo.actual_days IS NOT NULL
GROUP BY lo.seller_state, lo.customer_state, lo.actual_days;
GO