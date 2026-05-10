-- ---------------------------------------------------------------------
-- STAGE 4: DATA WAREHOUSE TABLE (Gold Layer)
-- One wide table joining all staging and aggregation outputs into
-- a single view for analysts, dashboards and downstream models.
--
-- LEFT JOINs are used so every customer appears even with no 
-- billing or session history yet. INNER JOINs would silently drop
-- new customers — which is wrong. COALESCE converts all NULLs to 
-- 0 to keep arithmetic safe. agg_country_revenue adds country-level
-- revenue and ARPU context to each customer row.
-- ---------------------------------------------------------------------

CREATE OR REPLACE TABLE `datatel-pipeline.datatel.dw_user_analytics` AS
SELECT
    c.customer_id,
    c.customer_name,
    c.email,
    c.country,
    COALESCE(r.total_revenue, 0) AS total_revenue,
    COALESCE(r.total_transactions, 0) AS total_transactions,
    COALESCE(u.total_data_used_mb, 0) AS total_data_used_mb,
    COALESCE(u.avg_session_duration_sec, 0) AS avg_session_duration_sec,
    COALESCE(u.total_sessions, 0) AS total_sessions,
    COALESCE(a.arpu, 0) AS arpu,
    COALESCE(s.short_sessions, 0) AS short_sessions,
    COALESCE(s.medium_sessions, 0) AS medium_sessions,
    COALESCE(s.long_sessions, 0) AS long_sessions,
    COALESCE(
        SAFE_DIVIDE(u.total_data_used_mb, u.total_sessions), 0
    ) AS avg_data_per_session_mb,
    COALESCE(cr.total_revenue, 0) AS country_total_revenue,
    COALESCE(cr.avg_arpu, 0) AS country_avg_arpu
FROM `datatel-pipeline.datatel.stg_customers` c
LEFT JOIN `datatel-pipeline.datatel.agg_user_revenue` r
    ON c.customer_id = r.customer_id
LEFT JOIN `datatel-pipeline.datatel.agg_user_usage` u
    ON c.customer_id = u.customer_id
LEFT JOIN `datatel-pipeline.datatel.agg_arpu` a
    ON c.customer_id = a.customer_id
LEFT JOIN `datatel-pipeline.datatel.agg_session_distribution` s
    ON c.customer_id = s.customer_id
LEFT JOIN `datatel-pipeline.datatel.agg_country_revenue` cr
    ON c.country = cr.country;