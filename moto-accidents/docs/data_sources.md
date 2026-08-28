# Data sources — powered two/three-wheeler (PTW) accident data

Status legend: ✅ direct download, no registration · 🔑 free registration required · 🌐 must be reachable from the Databricks workspace (and from the Claude Code environment if Claude is to verify schemas).

## Network allowlist

Any environment that runs ingestion (the Databricks workspace, and the Claude Code
cloud environment if its network policy is set to a domain allowlist rather than
"Allow all") needs outbound HTTPS to:

| Purpose | Domains |
|---|---|
| UK (DfT STATS19) | `data.dft.gov.uk`, `www.gov.uk` |
| France (BAAC) | `www.data.gouv.fr`, `static.data.gouv.fr`, `object.files.data.gouv.fr` |
| Germany (Unfallatlas) | `unfallatlas.statistikportal.de`, `www.statistikportal.de` |
| Spain (DGT) | `www.dgt.es`, `sedeapl.dgt.gob.es`, `datos.gob.es` |
| Italy (ISTAT) | `www.istat.it`, `esploradati.istat.it` |
| Japan (NPA) | `www.npa.go.jp` |
| Taiwan | `data.gov.tw`, `od.moi.gov.tw` |

## Phase 1 countries

### United Kingdom (Great Britain) — DfT STATS19 ✅

- Landing page: https://www.gov.uk/government/statistical-data-sets/road-safety-statistics-data-tables
- Direct CSV endpoints (pattern):
  - Per year (1979 onward for recent-format files):
    `https://data.dft.gov.uk/road-accidents-safety-data/dft-road-casualty-statistics-{collision|casualty|vehicle}-{year}.csv`
  - Full history in one file each:
    `https://data.dft.gov.uk/road-accidents-safety-data/dft-road-casualty-statistics-{collision|casualty|vehicle}-1979-latest-published-year.csv`
  - Data guide (code lists / value labels, xlsx):
    published alongside on the same page, filename like
    `dft-road-casualty-statistics-road-safety-open-dataset-data-guide-{year}.xlsx`
- History: 1979 → latest published year (annual release each September; latest = 2023/2024).
- Grain: three files — collision, vehicle (one row per vehicle involved), casualty.
- PTW detail: **best in class** — vehicle type split by engine-capacity band, exact
  `engine_capacity_cc`, `propulsion_code` (petrol/electric/…), `age_of_vehicle`,
  `generic_make_model` (recent years) → supports style classification (sportsbike /
  scooter / etc.) via a make-model seed mapping.
- Licence: Open Government Licence v3 (attribution required).
- Note: Great Britain only. Northern Ireland is published separately by PSNI
  (https://www.psni.police.uk/about-us/our-publications-and-reports/official-statistics/road-traffic-collision-statistics) — optional later add.

### France — BAAC (ONISR) ✅

- Dataset page (2005–2024): https://www.data.gouv.fr/datasets/bases-de-donnees-annuelles-des-accidents-corporels-de-la-circulation-routiere-annees-de-2005-a-2024
- Resource URLs are content-hashed on `static.data.gouv.fr` / `object.files.data.gouv.fr`
  → resolve them at runtime via the data.gouv.fr API:
  `https://www.data.gouv.fr/api/1/datasets/bases-de-donnees-annuelles-des-accidents-corporels-de-la-circulation-routiere-annees-de-2005-a-2024/`
- History: 2005 → 2024. Four CSVs per year: `caracteristiques`/`caract`, `lieux`,
  `vehicules`, `usagers`.
- PTW detail: `catv` distinguishes moped / scooter / motorcycle in capacity bands
  (≤50, 51–125, >125) and 3-wheelers (41–43); `motor` (2019+) gives power source.
  No make/model, no vehicle age.
- Licence: Licence Ouverte / Open Licence (Etalab).

### Germany — Unfallatlas (Destatis / Statistikportal) ✅

- Landing + open data: https://unfallatlas.statistikportal.de/ ("Opendata" section)
- Yearly CSV zips, e.g. `Unfallorte{YYYY}_EPSG25832_CSV.zip` (naming varies slightly
  by year — the ingestion script tries the known patterns).
- History: **2016 → latest** only (earlier years exist only as aggregate tables via
  Destatis GENESIS, table group 46241 — optional enrichment for long-run trends).
- Grain: one row per accident with **participation flags only** (`IstKrad` = a
  motorcycle/moped was involved). No per-vehicle records, no capacity, no rider age.
- Licence: Datenlizenz Deutschland – Namensnennung 2.0.

## Phase 2 countries

### Spain — DGT microdata ✅ (verify — believed direct)

- Microdata page (per year, e.g. 2023):
  https://www.dgt.es/menusecundario/dgt-en-cifras/dgt-en-cifras-detalle/Ficheros-microdatos-de-accidentes-con-victimas-2023/
- Catalogued on https://datos.gob.es/en/catalogo?tags=DGT
- History: microdata files published for ~1993 onward (format break around 2014/2015).
- PTW detail: vehicle type with capacity bands (ciclomotor, motocicleta ≤125cc, >125cc).
- Licence: reuse permitted with attribution (see per-dataset terms).

### Italy — ISTAT road accidents microdata 🔑

- Public-use micro.stat files: https://www.istat.it/en/microdata/survey-on-road-accidents-resulting-in-death-or-injury-2/
- **Registration required (free ISTAT account)** — this is the one source the user
  must sign up for. Downloads are session-authenticated, so ingestion is
  semi-manual (download → drop into the landing volume) or scripted with stored
  credentials.
- History: public-use microdata 2010 →; aggregates further back via I.Stat.
- Licence: CC BY.

### Japan — National Police Agency open data ✅

- Open data page: https://www.npa.go.jp/publications/statistics/koutsuu/opendata/index_opendata.html
- Annual accident-level CSVs (honhyo/hojuhyo) from 2019 →. Shift-JIS encoded,
  Japanese code lists — needs a translation/mapping seed.

### Taiwan ✅

- Historical accident data: https://data.gov.tw/en/datasets/12197

### Other Asia / EU-wide fallback

- Most other Asian countries publish aggregates only. For comparable country-level
  KPIs use ITF/IRTAD: https://www.itf-oecd.org/irtad-road-safety-database
- EU CARE database is not public at microdata level.

## Refresh cadence

All sources are annual batch releases (Sept for UK, ~autumn for FR/DE/ES/IT), with
occasional back-revisions. A monthly scheduled run that checks for new/changed files
is sufficient; ingestion is idempotent per (country, year, file).
