
-- PIPELINE ARCHITECTURE — MEDALLION PATTERN
-- This pipeline follows the Medallion Architecture pattern taught
-- in class, using different naming conventions:
--
-- Bronze Layer → src_* tables (raw data from source systems)
-- Silver Layer → stg_* tables (cleaned, typed, deduplicated)
-- Gold Layer   → agg_* and dw_* tables (aggregated, business-ready
--------------------------------------------------------------------


--Union All is used because we are joining table without related columns

SELECT 'src_billing_transactions' AS table_name, COUNT(*) AS row_count FROM src_billing_transactions
UNION ALL
SELECT 'src_network_sessions', COUNT(*) FROM src_network_sessions
UNION ALL
SELECT 'src_customers', COUNT(*) FROM src_customers;

-- Stage 1: Data Quality Checks

--Check: Nulls in src_network_sessions
-- Risk: Sessions without a customer_id silently drop usage 
-- from analytics, distorting churn detection.
-- 0 Null row found
SELECT *
FROM src_network_sessions
WHERE session_id IS NULL
   OR customer_id IS NULL;

--Check: Nulls in src_billing_transactions
-- Risk: Transactions without a customer_id cannot be attributed 
-- to anyone, leading to lost or misaggregated revenue.
-- 0 Null row found
SELECT *
FROM src_billing_transactions
WHERE transaction_id IS NULL
   OR customer_id IS NULL;
 
--Check: Duplicates in src_billing_transactions
--Risk: Retry events cause double-counting, affecting revenue.
--Result : 30,000 duplicate ids found
SELECT transaction_id, COUNT(*) AS dups
FROM src_billing_transactions
GROUP BY transaction_id
HAVING COUNT(*) > 1
ORDER BY dups DESC;

--Check: Duplicates in src_network_sessions
-- Risk: Logging retries inflate usage metrics and 
-- make inactive customers appear active.
-- Result: 60,000 duplicate session IDs found
-- Fix: Both will be deduplicated in Stage 2 using ROW_NUMBER()
SELECT session_id, COUNT(*) AS dups
FROM src_network_sessions
GROUP BY session_id
HAVING COUNT(*) > 1
ORDER BY dups DESC;
