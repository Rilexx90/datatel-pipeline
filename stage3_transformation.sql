-- ================================================================
-- STAGE 3: TRANSFORMATION LAYER (Gold Layer)
-- With clean staging tables ready, I now build focused aggregation 
-- tables. Each one answers exactly one business question. Keeping 
-- them separate makes them easier to test and maintain.
-- ================================================================


-- agg_user_revenue
-- How much has each customer paid, and how many times?
-- Simple aggregation from the cleaned billing table.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.agg_user_revenue` AS
SELECT
    customer_id,
    SUM(amount) AS total_revenue,
    COUNT(*) AS total_transactions
FROM `datatel-pipeline.datatel.stg_billing`
GROUP BY customer_id;


-- agg_user_usage
-- How much data has each customer used, and how long are 
-- their sessions on average?
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.agg_user_usage` AS
SELECT
    customer_id,
    SUM(data_used_mb) AS total_data_used_mb,
    AVG(session_duration_sec) AS avg_session_duration_sec,
    COUNT(*) AS total_sessions
FROM `datatel-pipeline.datatel.stg_sessions`
GROUP BY customer_id;


-- agg_monthly_revenue
-- How does each customer's revenue break down month by month?
-- DATE_TRUNC truncates timestamps to the first day of each month
-- so we can group consistently regardless of the exact date.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.agg_monthly_revenue` AS
SELECT
    customer_id,
    DATE_TRUNC(transaction_ts, MONTH) AS month,
    SUM(amount) AS monthly_revenue
FROM `datatel-pipeline.datatel.stg_billing`
GROUP BY customer_id, DATE_TRUNC(transaction_ts, MONTH);


-- agg_arpu (Average Revenue Per User)
-- What does each customer generate per active month on average?
-- NULLIF prevents a divide-by-zero crash by returning NULL when 
-- active_months = 0. Dividing by NULL gives NULL, not an error.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.agg_arpu` AS
SELECT
    customer_id,
    SUM(amount) AS total_revenue,
    COUNT(DISTINCT DATE_TRUNC(transaction_ts, MONTH)) AS active_months,
    SUM(amount) / NULLIF(
        COUNT(DISTINCT DATE_TRUNC(transaction_ts, MONTH)), 0
    ) AS arpu
FROM `datatel-pipeline.datatel.stg_billing`
GROUP BY customer_id;


-- session_buckets
-- I label every session as short, medium or long based on duration.
-- Keeping the bucketing separate from the aggregation means if the 
-- thresholds ever change, I only update this one table.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.session_buckets` AS
SELECT
    session_id,
    customer_id,
    session_duration_sec,
    CASE
        WHEN session_duration_sec < 60 THEN 'short'
        WHEN session_duration_sec BETWEEN 60 AND 299 THEN 'medium'
        ELSE 'long'
    END AS session_type
FROM `datatel-pipeline.datatel.stg_sessions`;


-- agg_session_distribution
-- How many short, medium and long sessions does each customer have?
-- Built from session_buckets to keep the logic clean and testable.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.agg_session_distribution` AS
SELECT
    customer_id,
    COUNTIF(session_type = 'short') AS short_sessions,
    COUNTIF(session_type = 'medium') AS medium_sessions,
    COUNTIF(session_type = 'long') AS long_sessions
FROM `datatel-pipeline.datatel.session_buckets`
GROUP BY customer_id;

CREATE OR REPLACE TABLE `datatel-pipeline.datatel.agg_country_revenue` AS
SELECT
    c.country,
    SUM(r.total_revenue) AS total_revenue,
    AVG(a.arpu) AS avg_arpu
FROM `datatel-pipeline.datatel.stg_customers` c
LEFT JOIN `datatel-pipeline.datatel.agg_user_revenue` r
    ON c.customer_id = r.customer_id
LEFT JOIN `datatel-pipeline.datatel.agg_arpu` a
    ON c.customer_id = a.customer_id
GROUP BY c.country
ORDER BY total_revenue DESC;