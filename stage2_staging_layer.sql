-- ----------------------------------------------------------------
-- STAGE 2: STAGING LAYER (Silver Layer)
-- Now that I know what's broken, I clean it here. Each table is 
-- deduplicated, typed correctly, and standardised. No business 
-- metrics are calculated yet — just making the data safe to use.
-------------------------------------------------------------------


-- stg_billing
-- Three problems to fix: duplicate transaction IDs from billing 
-- retries, NULL amounts from failed transactions, and transaction 
-- dates stored as plain text instead of proper timestamps.
-- I use ROW_NUMBER() instead of DISTINCT because duplicates share 
-- the same transaction_id but differ in timestamp. DISTINCT would 
-- keep both copies. ROW_NUMBER() lets me rank them and keep only 
-- the most recent one — which is the correct business record.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.stg_billing` AS
WITH ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_id
            ORDER BY transaction_date DESC
        ) AS row_num
    FROM `datatel-pipeline.datatel.src_billing_transactions`
)
SELECT
    transaction_id,
    customer_id,
    COALESCE(amount, 0) AS amount,
    CAST(transaction_date AS TIMESTAMP) AS transaction_ts
FROM ranked
WHERE row_num = 1;


-- stg_sessions
-- Fixes four issues: text timestamps, NULL data usage values,
-- missing session duration, and invalid durations where end_time  
-- comes before start_time due to clock synchronisation errors.
-- TIMESTAMP_DIFF calculates duration in seconds. The CASE 
-- statement guards against negative durations by setting them to 0.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.stg_sessions` AS
SELECT
    session_id,
    customer_id,
    CAST(start_time AS TIMESTAMP) AS start_time,
    CAST(end_time AS TIMESTAMP) AS end_time,
    COALESCE(data_used_mb, 0) AS data_used_mb,
    CASE
        WHEN CAST(end_time AS TIMESTAMP) > CAST(start_time AS TIMESTAMP)
        THEN TIMESTAMP_DIFF(
            CAST(end_time AS TIMESTAMP),
            CAST(start_time AS TIMESTAMP),
            SECOND
        )
        ELSE 0
    END AS session_duration_sec
FROM `datatel-pipeline.datatel.src_network_sessions`;


-- stg_customers
-- Fixes inconsistent name capitalisation, mixed-case emails,
-- NULL country values from legacy migration, and text timestamps.
-- INITCAP capitalises each word. LOWER standardises emails.
-- COALESCE fills missing countries with 'Nigeria' as default.
CREATE OR REPLACE TABLE `datatel-pipeline.datatel.stg_customers` AS
SELECT
    customer_id,
    INITCAP(name) AS customer_name,
    LOWER(email) AS email,
    COALESCE(country, 'Nigeria') AS country,
    CAST(created_at AS TIMESTAMP) AS created_at
FROM `datatel-pipeline.datatel.src_Customers`;