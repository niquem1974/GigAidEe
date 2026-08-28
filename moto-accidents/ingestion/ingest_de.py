"""Germany Unfallatlas ingestion (2016 -> latest).

Yearly CSV zips from statistikportal.de; the download filename pattern has varied
across years, so several known patterns are tried per year. Bronze table:
de_unfallatlas (all years; column drift handled downstream in dbt staging).
"""

import zipfile
from pathlib import Path

import requests

from common import DEFAULT_CATALOG, USER_AGENT, LandedFile, land_file, load_bronze_csv

BASE = "https://unfallatlas.statistikportal.de/app/UnfalldatenDownload"
URL_PATTERNS = (
    "{base}/Unfallorte{year}_EPSG25832_CSV.zip",
    "{base}/Unfallorte_{year}_EPSG25832_CSV.zip",
    "{base}/csv_Unfallorte{year}.zip",
)


def _find_url(year: int) -> str | None:
    for pattern in URL_PATTERNS:
        url = pattern.format(base=BASE, year=year)
        r = requests.head(url, headers={"User-Agent": USER_AGENT},
                          allow_redirects=True, timeout=60)
        if r.status_code == 200:
            return url
    return None


def _extract_csv(landed: LandedFile) -> LandedFile:
    zpath = Path(landed.path)
    with zipfile.ZipFile(zpath) as zf:
        csv_names = [n for n in zf.namelist() if n.lower().endswith(".csv")]
        if not csv_names:
            raise FileNotFoundError(f"no csv inside {zpath}")
        # yearly zips contain a single data csv (plus docs); take the largest
        name = max(csv_names, key=lambda n: zf.getinfo(n).file_size)
        out = zpath.parent / Path(name).name
        with zf.open(name) as src, open(out, "wb") as dst:
            dst.write(src.read())
    return LandedFile(landed.country, landed.dataset, landed.year, str(out),
                      landed.url, landed.sha256, landed.downloaded_at)


def run(spark, years: range = range(2016, 2026)) -> None:
    for year in years:
        url = _find_url(year)
        if url is None:
            print(f"unfallatlas: no download found for {year}, skipping")
            continue
        landed = land_file("de", "unfallatlas", year, url)
        csv = _extract_csv(landed)
        load_bronze_csv(spark, csv, "de_unfallatlas", sep=";")


if __name__ == "__main__":
    from pyspark.sql import SparkSession

    spark = SparkSession.builder.getOrCreate()
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {DEFAULT_CATALOG}.bronze")
    run(spark)
