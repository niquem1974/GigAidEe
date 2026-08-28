"""Fetch just the header row of each source file and diff against expectations.

Run this from any network-enabled environment (no Spark needed) BEFORE the first
full ingest: it streams only the first chunk of each CSV, prints the actual
columns, and diffs them against EXPECTED below (which mirrors docs/schemas.md).
Update docs/schemas.md and the dbt staging models with whatever this reports.
"""

import csv
import io
import zipfile

import requests

UA = {"User-Agent": "moto-accidents-pipeline/0.1 schema-check"}

EXPECTED = {
    "uk_vehicle": {
        "url": "https://data.dft.gov.uk/road-accidents-safety-data/dft-road-casualty-statistics-vehicle-2023.csv",
        "sep": ",",
        "columns": [
            "accident_index", "accident_year", "accident_reference",
            "vehicle_reference", "vehicle_type", "towing_and_articulation",
            "vehicle_manoeuvre", "junction_location", "skidding_and_overturning",
            "hit_object_in_carriageway", "vehicle_leaving_carriageway",
            "hit_object_off_carriageway", "first_point_of_impact",
            "vehicle_left_hand_drive", "journey_purpose_of_driver", "sex_of_driver",
            "age_of_driver", "age_band_of_driver", "engine_capacity_cc",
            "propulsion_code", "age_of_vehicle", "generic_make_model",
            "driver_imd_decile", "driver_home_area_type",
        ],
    },
    "uk_collision": {
        "url": "https://data.dft.gov.uk/road-accidents-safety-data/dft-road-casualty-statistics-collision-2023.csv",
        "sep": ",",
        "columns": None,  # print only
    },
    "uk_casualty": {
        "url": "https://data.dft.gov.uk/road-accidents-safety-data/dft-road-casualty-statistics-casualty-2023.csv",
        "sep": ",",
        "columns": None,
    },
    "fr_vehicules_2023": {
        "url": None,  # resolved via ingest_fr.list_resources()
        "sep": ";",
        "columns": ["Num_Acc", "id_vehicule", "num_veh", "senc", "catv", "obs",
                    "obsm", "choc", "manv", "motor", "occutc"],
    },
    "de_unfallatlas_2023": {
        "url": "https://unfallatlas.statistikportal.de/app/UnfalldatenDownload/Unfallorte2023_EPSG25832_CSV.zip",
        "sep": ";",
        "zip": True,
        "columns": None,
    },
}


def header_of(url: str, sep: str, is_zip: bool = False) -> list[str]:
    if is_zip:
        r = requests.get(url, headers=UA, timeout=300)
        r.raise_for_status()
        with zipfile.ZipFile(io.BytesIO(r.content)) as zf:
            name = max((n for n in zf.namelist() if n.lower().endswith(".csv")),
                       key=lambda n: zf.getinfo(n).file_size)
            first_line = zf.open(name).readline().decode("utf-8", "replace")
    else:
        with requests.get(url, headers=UA, stream=True, timeout=120) as r:
            r.raise_for_status()
            first_line = next(r.iter_lines(decode_unicode=True))
    return next(csv.reader([first_line], delimiter=sep))


def main() -> None:
    try:
        from ingest_fr import ENTITY_PATTERNS, list_resources  # noqa: F401
        for res in list_resources():
            if res.get("title", "").strip().lower() in ("vehicules-2023.csv",
                                                        "vehicules_2023.csv"):
                EXPECTED["fr_vehicules_2023"]["url"] = res["url"]
    except Exception as exc:  # data.gouv API unreachable — still check the rest
        print(f"fr: could not resolve resource URL ({exc})")

    for name, spec in EXPECTED.items():
        if not spec["url"]:
            continue
        try:
            actual = header_of(spec["url"], spec["sep"], spec.get("zip", False))
        except Exception as exc:
            print(f"{name}: FETCH FAILED — {exc}")
            continue
        print(f"\n{name}: {actual}")
        if spec["columns"]:
            missing = [c for c in spec["columns"] if c not in actual]
            extra = [c for c in actual if c not in spec["columns"]]
            status = "OK" if not missing else f"MISSING {missing}"
            print(f"{name}: {status}" + (f" | extra: {extra}" if extra else ""))


if __name__ == "__main__":
    main()
