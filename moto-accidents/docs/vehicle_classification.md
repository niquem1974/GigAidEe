# PTW classification design

Goal: categorise every powered two/three-wheeler involvement into consistent groups:
type, engine capacity, power source, vehicle age, and (where possible) style.

## What each source can support

| Attribute | UK | France | Germany | Spain | Italy |
|---|---|---|---|---|---|
| PTW involved (y/n) | ✅ | ✅ | ✅ (`IstKrad`) | ✅ | ✅ |
| Type (moto vs scooter vs moped) | partial¹ | ✅ (`catv`) | ❌ | partial (moped vs moto) | ✅ |
| Capacity band | ✅ exact cc | ✅ (≤50/51–125/>125) | ❌ | ✅ (≤125/>125) | ✅ |
| Power source | ✅ (`propulsion_code`) | ✅ 2019+ (`motor`) | ❌ | verify | verify |
| Vehicle age | ✅ (`age_of_vehicle`) | ❌ | ❌ | verify | verify |
| Make/model → style² | ✅ ~2020+ (`generic_make_model`) | ❌ | ❌ | ❌ | ❌ |
| Vehicle weight | ❌ | ❌ | ❌ | ❌ | ❌ |

¹ UK codes bands by capacity, not body style; style comes from make/model mapping.
² Style = sportsbike / naked-commuter / adventure-touring / cruiser / scooter /
maxi-scooter / supermoto / off-road. Assigned by `seed_make_model_style.csv`,
which maps normalised `generic_make_model` strings (e.g. `YAMAHA MT-07` →
naked-commuter, `HONDA PCX 125` → scooter, `BMW R1250GS` → adventure-touring).
The seed starts with the ~200 highest-frequency models and grows iteratively —
a helper model `stg_uk__unmapped_models` lists remaining unmapped models by frequency.

Vehicle **weight** exists in no police dataset. If needed later, join style/model to an
external homologation table (kerb-weight by model) — flagged as out of scope for v1.

"Primary vehicle involved" is not derivable in any source; the model counts every
PTW involvement, and `fct_ptw_involvements.is_only_vehicle` flags single-vehicle
accidents as the closest proxy.

## Harmonised dimension (`dim_ptw_class`)

Grain: one row per (ptw_type, capacity_band, power_source).

- `ptw_type`: `motorcycle` | `scooter` | `moped` | `tricycle` | `unknown_ptw`
- `capacity_band`: `le_50` | `51_125` | `126_500` | `gt_500` | `electric` | `unknown`
  (UK exact cc is additionally kept on the fact as `engine_capacity_cc`; the band is
  derived from cc when the type code doesn't already imply it)
- `power_source`: `ice` | `electric` | `hybrid` | `unknown`

Mappings live in dbt seeds so they are reviewable data, not buried logic:
- `seed_uk_vehicle_type.csv` — STATS19 `vehicle_type`/`casualty_type` codes incl. historic 103–106
- `seed_fr_catv.csv` — BAAC `catv` codes incl. pre-2006 historic codes
- `seed_es_vehicle_type.csv` — DGT codes (populate at ES onboarding)
- `seed_severity_map.csv` — per-country severity code → harmonised severity
- `seed_make_model_style.csv` — UK make/model → style (starter set, grows over time)
