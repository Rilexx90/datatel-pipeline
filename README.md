# datatel-pipeline
# DataTel Communications — Data Pipeline

A end-to-end data engineering pipeline built with SQL, Python and BigQuery.

## Pipeline Stages
- **Stage 1** — Data quality checks (nulls and duplicates)
- **Stage 2** — Staging layer (cleaning, deduplication, casting)
- **Stage 3** — Transformation layer (aggregations)
- **Stage 4** — Data warehouse table (dw_user_analytics)
- **Stage 5** — Analytical queries (segmentation, churn, revenue)
- **Stage 6** — Incremental loading

## Tools Used
- Python (data generation and loading)
- PostgreSQL (source tables)
- Google BigQuery (staging, transformation, warehouse)
- VS Code

## Architecture
Follows the Medallion Architecture pattern:
- Bronze → src_* tables (raw source data)
- Silver → stg_* tables (cleaned and typed)
- Gold → agg_* and dw_* tables (business-ready)
