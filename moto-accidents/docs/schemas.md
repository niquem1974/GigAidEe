# Source schemas & drift notes

⚠️ Compiled from the published specifications and known dataset formats. The Claude
Code environment this was authored in had no network access to the source domains,
so **every schema below must be verified against real files on first ingest**
(`ingestion/verify_schemas.py` does this and diffs against the expected columns here).

## UK — STATS19 (3 files, comma CSV, header row)

### collision (`dft-road-casualty-statistics-collision-*.csv`)
Key columns: `accident_index` (PK), `accident_year`, `accident_reference`,
`longitude`, `latitude`, `police_force`, `accident_severity` (1 fatal / 2 serious / 3 slight),
`number_of_vehicles`, `number_of_casualties`, `date` (dd/mm/yyyy), `day_of_week`, `time`,
`local_authority_district`, `first_road_class`, `road_type`, `speed_limit`,
`junction_detail`, `junction_control`, `light_conditions`, `weather_conditions`,
`road_surface_conditions`, `urban_or_rural_area`.

### vehicle
`accident_index`, `accident_year`, `accident_reference`, `vehicle_reference`,
`vehicle_type`, `towing_and_articulation`, `vehicle_manoeuvre`, `junction_location`,
`skidding_and_overturning`, `hit_object_in_carriageway`, `vehicle_leaving_carriageway`,
`hit_object_off_carriageway`, `first_point_of_impact`, `vehicle_left_hand_drive`,
`journey_purpose_of_driver`, `sex_of_driver`, `age_of_driver`, `age_band_of_driver`,
`engine_capacity_cc`, `propulsion_code`, `age_of_vehicle`, `generic_make_model`,
`driver_imd_decile`, `driver_home_area_type`.

PTW `vehicle_type` codes (see seed `seed_uk_vehicle_type.csv`):
2 (≤50cc), 3 (51–125cc), 4 (126–500cc), 5 (>500cc), 23 (electric motorcycle),
97 (motorcycle unknown cc), 103–106 (historic 1979–2004 codes).

### casualty
`accident_index`, `accident_year`, `accident_reference`, `vehicle_reference`,
`casualty_reference`, `casualty_class` (driver/passenger/pedestrian), `sex_of_casualty`,
`age_of_casualty`, `age_band_of_casualty`, `casualty_severity` (1/2/3),
`pedestrian_location`, `pedestrian_movement`, `car_passenger`, `bus_or_coach_passenger`,
`casualty_type` (same code list as vehicle_type → identifies motorcyclist casualties),
`casualty_imd_decile`, `casualty_home_area_type`.

### Drift
- `accident_index` format changed in 2004; the combined 1979-latest files normalise this.
- Severity: from 2016 some forces use injury-based reporting (CRASH/COPA) — DfT
  publishes adjusted-severity columns/files; decide whether to use adjusted series.
- `generic_make_model` only populated in recent years (~2020+); nulls elsewhere.
- Value `-1` = missing/unknown throughout.

## France — BAAC (4 files per year)

Separator: `,` up to 2018, `;` from 2019. Decimal comma in lat/long for some years.
Join key: `Num_Acc`; from 2019 also `id_vehicule` (vehicles↔users).

- `caracteristiques` (`caract-YYYY`): `Num_Acc`, `jour`, `mois`, `an`, `hrmn`, `lum`,
  `dep`, `com`, `agg`, `int`, `atm`, `col`, `adr`, `lat`, `long`.
  Drift: `an` is 2-digit pre-2019, 4-digit after; `hrmn` `hmm`→`hh:mm`; `dep` zero-padding differs.
- `lieux`: `Num_Acc`, `catr`, `voie`, `circ`, `nbv`, `vosp`, `prof`, `plan`, `surf`,
  `infra`, `situ`, `vma` (speed limit, 2019+).
- `vehicules`: `Num_Acc`, `id_vehicule` (2019+), `num_veh`, `senc`, `catv`, `obs`,
  `obsm`, `choc`, `manv`, `motor` (power source, 2019+), `occutc`.
  PTW `catv`: 02 moped ≤50 · 30 scooter ≤50 · 31 moto 51–125 · 32 scooter 51–125 ·
  33 moto >125 · 34 scooter >125 · 41/42/43 3-wheelers · historic 04/05/06 (pre-2006).
- `usagers`: `Num_Acc`, `id_usager` (2021+), `id_vehicule`, `num_veh`, `place`, `catu`,
  `grav` (1 unharmed / 2 killed / 3 hospitalised / 4 slight), `sexe`, `an_nais`,
  `trajet`, `secu1..3` (helmet etc.), `locp`, `actp`, `etatp`.

Killed = within 30 days (aligned with EU definition since 2005 series).

## Germany — Unfallatlas (1 file per year)

Columns (2019+ vintage): `OBJECTID`, `UIDENTSTLAE`, `ULAND`, `UREGBEZ`, `UKREIS`,
`UGEMEINDE`, `UJAHR`, `UMONAT`, `USTUNDE`, `UWOCHENTAG`,
`UKATEGORIE` (1 fatal / 2 serious / 3 slight — accident's worst outcome),
`UART`, `UTYP1`, `ULICHTVERH`, `IstRad`, `IstPKW`, `IstFuss`, `IstKrad`,
`IstGkfz`, `IstSonstige`, `STRZUSTAND`, `LINREFX`, `LINREFY`, `XGCSWGS84`, `YGCSWGS84`.

Drift: 2016 lacks `IstGkfz` (merged in `IstSonstige`); `STRZUSTAND` named
`IstStrassenzustand` in some years; decimal commas in WGS84 coords; not all
Bundesländer participate in the earliest years (coverage grows to national by ~2021 —
document coverage per year in gold, or trend analysis will mislead).

`IstKrad` covers Kraftrad = motorcycles **and** mopeds; no finer split available.

## Spain — DGT microdata (verify on first ingest)

Per-year zip with accident / vehicle / person tables (format break ~2014/2015; older
files fixed-width with a design document). Vehicle type distinguishes ciclomotor,
motocicleta ≤125cc, motocicleta >125cc; person table has injury outcome
(killed-30-days / hospitalised / slight). Exact column names to be captured by
`verify_schemas.py` once network access exists.

## Harmonisation targets (gold)

- `dim_severity`: killed (30-day), serious/hospitalised, slight, unharmed — with a
  per-country `definition_note` (serious ≠ identical across countries).
- `dim_ptw_class`: `ptw_type` (motorcycle / scooter / moped / tricycle / unknown_ptw)
  × `capacity_band` (≤50 / 51–125 / 126–500 / >500 / electric / unknown)
  × `power_source` (ice / electric / hybrid / unknown).
  Style (sportsbike / commuter / maxi-scooter…) and vehicle weight are **not** in any
  police dataset; style is derivable for the UK only via `generic_make_model` →
  `seed_make_model_style.csv`. Weight would need an external homologation lookup.
- Facts at two grains: `fct_ptw_involvements` (one row per PTW vehicle in an
  accident — the primary analytical grain; "primary vehicle" is not identifiable in
  any source, all involved PTWs are counted) and `fct_ptw_casualties` (one row per
  injured/killed PTW rider or passenger, where the source supports it: UK, FR, ES, IT).
  Germany joins at accident level only (`fct_ptw_accidents`).
