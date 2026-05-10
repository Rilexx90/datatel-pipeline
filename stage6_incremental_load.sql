-- ================================================================
-- STAGE 6: INCREMENTAL LOAD
-- Re-running the full pipeline daily becomes expensive at scale.
-- Instead of rebuilding stg_billing from scratch every time, I 
-- append only the new records that arrived since the last run.
-- This is more efficient and avoids reprocessing historical data.
-- ================================================================


-- Incremental INSERT for stg_billing
-- The scalar subquery dynamically fetches the latest timestamp 
-- already in stg_billing. Only records newer than that are added.
-- This way the pipeline always picks up exactly where it left off.
INSERT INTO `datatel-pipeline.datatel.stg_billing`
SELECT
    transaction_id,
    customer_id,
    COALESCE(amount, 0) AS amount,
    CAST(transaction_date AS TIMESTAMP) AS transaction_ts
FROM `datatel-pipeline.datatel.src_billing_transactions`
WHERE CAST(transaction_date AS TIMESTAMP) > (
    SELECT MAX(transaction_ts) FROM `datatel-pipeline.datatel.stg_billing`
);


-- Data freshness check
-- A quick way to verify the pipeline ran successfully.
-- If this timestamp is recent, the pipeline is healthy.
-- If it's stale, something went wrong and needs investigation.
SELECT MAX(transaction_ts) AS last_loaded_timestamp
FROM `datatel-pipeline.datatel.stg_billing`;


-- To extend this pattern to stg_sessions, apply the same logic:
-- INSERT INTO stg_sessions
-- SELECT ... FROM src_network_sessions
-- WHERE CAST(start_time AS TIMESTAMP) > (
--     SELECT MAX(start_time) FROM stg_sessions
-- );