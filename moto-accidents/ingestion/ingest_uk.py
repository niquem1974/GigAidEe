"""UK DfT STATS19 ingestion (Great Britain, 1979 -> latest).

Uses the combined full-history files (one per entity) rather than per-year files:
simplest way to get the full back-series, and DfT normalises historic format
changes in them. Bronze tables: uk_collision, uk_casualty, uk_vehicle.
"""

from common import DEFAULT_CATALOG, land_file, load_bronze_csv

BASE = "https://data.dft.gov.uk/road-accidents-safety-data"
ENTITIES = ("collision", "casualty", "vehicle")
FULL_HISTORY_SUFFIX = "1979-latest-published-year"


def run(spark, latest_year: int) -> None:
    for entity in ENTITIES:
        url = f"{BASE}/dft-road-casualty-statistics-{entity}-{FULL_HISTORY_SUFFIX}.csv"
        landed = land_file("uk", entity, latest_year, url)
        load_bronze_csv(spark, landed, f"uk_{entity}")


if __name__ == "__main__":
    from pyspark.sql import SparkSession

    spark = SparkSession.builder.getOrCreate()
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {DEFAULT_CATALOG}.bronze")
    run(spark, latest_year=2024)
