-- ================================================================
-- STAGE 5: ANALYTICAL QUERIES
-- Real business questions answered directly from the warehouse.
-- No data is stored here — these are query-time insights.
-- ================================================================


-- Top 10 customers by total lifetime revenue
-- Useful for identifying our most valuable customers
SELECT
    customer_id,
    customer_name,
    total_revenue
FROM `datatel-pipeline.datatel.dw_user_analytics`
ORDER BY total_revenue DESC
LIMIT 10;


-- Customer segmentation by revenue tier
-- Helps the business treat different customers differently
SELECT
    customer_id,
    customer_name,
    total_revenue,
    CASE
        WHEN total_revenue > 5000000 THEN 'High Value'
        WHEN total_revenue > 1000000 THEN 'Mid Value'
        ELSE 'Low Value'
    END AS customer_segment
FROM `datatel-pipeline.datatel.dw_user_analytics`
ORDER BY total_revenue DESC;


-- Churn risk detection
-- Flags customers with very low engagement as high risk.
-- Limitation: this rule would incorrectly flag newly registered 
-- customers who simply haven't had time to transact yet. A better 
-- approach would filter out customers created within the last 30 
-- days, or combine this with account age as an additional condition.
SELECT
    customer_id,
    customer_name,
    total_sessions,
    total_revenue,
    CASE
        WHEN total_sessions < 5 AND total_revenue < 1000 THEN 'High Risk'
        ELSE 'Active'
    END AS churn_risk
FROM `datatel-pipeline.datatel.dw_user_analytics`
ORDER BY total_sessions ASC;


-- Revenue vs usage mismatch
-- Finds customers consuming large amounts of data but paying very 
-- little. These users may be on outdated or under-priced plans 
-- and represent a revenue recovery opportunity for the business.
SELECT
    customer_id,
    customer_name,
    total_data_used_mb,
    total_revenue
FROM `datatel-pipeline.datatel.dw_user_analytics`
WHERE total_data_used_mb > 10000
  AND total_revenue < 500
ORDER BY total_data_used_mb DESC;