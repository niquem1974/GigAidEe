"""Spain DGT microdata ingestion — STUB (phase 2).

DGT publishes per-year microdata pages, e.g.
https://www.dgt.es/menusecundario/dgt-en-cifras/dgt-en-cifras-detalle/Ficheros-microdatos-de-accidentes-con-victimas-2023/
Downloads are believed to be direct (no registration); the exact file URLs and
in-zip table layout must be captured from a network-enabled environment before
this script can be completed. Format break ~2014/2015: older vintages are
fixed-width files with a separate record design document.

TODO (at ES onboarding):
1. Enumerate per-year page URLs and the zip/csv links on each.
2. Confirm encoding (likely latin-1) and separator.
3. Load accident / vehicle / person tables into bronze.es_accidentes,
   bronze.es_vehiculos, bronze.es_personas via common.load_bronze_csv.
"""

if __name__ == "__main__":
    raise SystemExit("ingest_es.py is a stub — see module docstring")
