"""France BAAC ingestion (2005 -> 2024).

Resource URLs on data.gouv.fr are content-hashed, so we resolve them through the
dataset API each run and match resources by filename. Separator flips from ',' to
';' in 2019 vintages. Bronze tables: fr_caracteristiques, fr_lieux, fr_vehicules,
fr_usagers (one table per entity, all years).
"""

import re

import requests

from common import DEFAULT_CATALOG, USER_AGENT, land_file, load_bronze_csv

DATASET_API = (
    "https://www.data.gouv.fr/api/1/datasets/"
    "bases-de-donnees-annuelles-des-accidents-corporels-de-la-circulation-routiere"
    "-annees-de-2005-a-2024/"
)
# filename stems per entity as they appear across vintages
ENTITY_PATTERNS = {
    "caracteristiques": r"^(caracteristiques|carcteristiques|caract)[-_](\d{4})\.csv$",
    "lieux": r"^lieux[-_](\d{4})\.csv$",
    "vehicules": r"^vehicules[-_](\d{4})\.csv$",
    "usagers": r"^usagers[-_](\d{4})\.csv$",
}


def list_resources() -> list[dict]:
    r = requests.get(DATASET_API, headers={"User-Agent": USER_AGENT}, timeout=60)
    r.raise_for_status()
    return r.json()["resources"]


def run(spark, years: range = range(2005, 2025)) -> None:
    resources = list_resources()
    for entity, pattern in ENTITY_PATTERNS.items():
        rx = re.compile(pattern, re.IGNORECASE)
        for res in resources:
            m = rx.match(res.get("title", "").strip())
            if not m:
                continue
            year = int(m.groups()[-1])
            if year not in years:
                continue
            landed = land_file("fr", entity, year, res["url"],
                               filename=f"{entity}-{year}.csv")
            sep = ";" if year >= 2019 else ","
            load_bronze_csv(spark, landed, f"fr_{entity}", sep=sep)


if __name__ == "__main__":
    from pyspark.sql import SparkSession

    spark = SparkSession.builder.getOrCreate()
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {DEFAULT_CATALOG}.bronze")
    run(spark)
