# Motorcycle (PTW) accident data platform

Medallion pipeline on Databricks consolidating government road-accident open data
across countries into a relational model of powered two/three-wheeler (PTW)
accidents, served to Power BI.

```
government open data ──► ingestion/ (Python, Databricks job)
      │                        lands files in a UC Volume, loads bronze as-is
      ▼
bronze.<country>_<entity>     (all string, lineage columns)
      ▼
dbt/ (dbt Core, Databricks adapter)
  silver: stg_* per country — typed, decoded, PTW-classified (seeds)
  gold:   dim_ptw_class, fct_ptw_involvements, fct_ptw_casualties, fct_ptw_accidents
      ▼
Power BI (Databricks SQL Warehouse connector → gold schema)
```

## Layout

- `docs/data_sources.md` — every source: URLs, history depth, licence, registration
  needs, and the **network allowlist** the running environment must have.
- `docs/schemas.md` — expected source schemas + known drift; verify on first ingest.
- `docs/vehicle_classification.md` — PTW categorisation design and per-country feasibility.
- `ingestion/` — per-country landing + bronze load scripts; `verify_schemas.py`
  checks real file headers against expectations from any network-enabled machine.
- `dbt/` — dbt Core project (staging/intermediate/marts + classification seeds).

## Bootstrap (once the Databricks workspace exists)

1. Unity Catalog: create catalog `moto_accidents`, schemas `bronze`, `silver`,
   `gold`, `reference`, and a volume `moto_accidents.landing.raw`.
2. Ensure the workspace has outbound HTTPS to the domains in
   `docs/data_sources.md` → *Network allowlist*.
3. Run `ingestion/verify_schemas.py` (no Spark needed) and reconcile any column
   differences into `docs/schemas.md` + the staging models.
4. Run ingestion jobs: `ingest_uk.py`, `ingest_fr.py`, `ingest_de.py`.
5. `cd dbt && dbt seed && dbt build` (no package deps — the one utility macro is vendored in `dbt/macros/`).
6. Orchestrate as one Databricks Workflow: [ingest tasks] → [dbt task: `dbt build`],
   scheduled monthly (sources release annually with occasional revisions).

## Serving

- **Power BI (free tier for now)**: connect Power BI Desktop to the SQL Warehouse
  (Get Data → Azure Databricks), Import mode, gold schema only. Note the free tier
  cannot use scheduled service refresh against Databricks — refresh from Desktop,
  or upgrade to Pro when sharing is needed.
- **Power Apps / Power Automate**: use the Azure Databricks connector for Power
  Platform to read gold tables in-app; trigger/monitor the Databricks job from
  Power Automate via the Jobs API. Keep orchestration itself in Databricks Workflows.

## Country status

| Country | Phase | Ingestion | dbt staging | Notes |
|---|---|---|---|---|
| UK (GB) | 1 | `ingest_uk.py` | ✅ | 1979→, richest PTW detail |
| France | 1 | `ingest_fr.py` | ✅ | 2005→ |
| Germany | 1 | `ingest_de.py` | ✅ | 2016→, accident grain only |
| Spain | 2 | stub | – | direct download (verify) |
| Italy | 2 | – | – | **needs ISTAT account** (see docs) |
| Japan | 3 | – | – | 2019→, Shift-JIS |
| Taiwan | 3 | – | – | |
