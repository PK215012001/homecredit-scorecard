
## Phase 1: Data Audit Procedure (Read-Only)

All 7 raw Home Credit tables were ingested into a local DuckDB warehouse (`home_credit.duckdb`) and audited using a standardized, read-only SQL workflow (`sql/01_data_audit.sql`). **No raw tables were mutated** during this phase; all cleaning and imputation rules were logged for downstream execution in Phase 2 (Feature Engineering) and Phase 3 (Train/Val/OOT Split).

### Standard Audit Workflow (Applied Per Table)

1. **Grain & Primary Key Integrity:** Verified logical primary keys (single and composite), null PK counts, and duplicate PK counts to map table granularity and eliminate join fan-out risk.
2. **Target Baseline Validation:** Confirmed target completeness (zero nulls/invalid labels) and locked in the portfolio baseline default rate (~8%) on `application_train`.
3. **Table Profiling:** Cached DuckDB `SUMMARIZE` outputs into session `TEMP TABLE`s to inspect column data types, null percentages, cardinality (`approx_unique`), min/max bounds and outliers using **IQR** without repeated full-table scans. This step basically does a simple overview of data.
4. **Missingness Triage (Structural Nulls & True nulls):** Classified high-null columns into *structural / N/A missingness* (e.g., non-applicable product types or unbooked loans) vs. *true missingness*, and tested default-rate separation on missingness flags before deciding to keep, flag, or drop.
5. **Categorical & Sentinel Sweep:** Unpivoted `VARCHAR` columns to audit category distributions and isolate placeholder codes (`'XNA'`, `'XAP'`) and numeric sentinels (`365243` in `DAYS_*` fields).
6. **Domain-Logic & Outlier Triage:** Combined exact quartile IQR checks (`QUANTILE_CONT`) with domain bounds (impossible future dates, negative limits/debts) to separate *true data corruption* from *expected credit skewness / zero-inflation* (which is left uncapped for WoE binning).
7. **Downstream Rule Logging:** Recorded concrete, table-level transformation rules (NULL conversion, zero-imputation where verified, anomaly flags) to be applied cleanly in Phase 2 SQL pipelines.
