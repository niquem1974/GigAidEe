"""Shared helpers for landing source files and loading bronze Delta tables.

Runs as a Databricks job task (or notebook). Files land in a Unity Catalog volume
under <landing_root>/<country>/<dataset>/<year>/, then load to bronze as-is with
lineage columns. Idempotent per (country, dataset, year): a file is re-downloaded
only if the remote ETag/Length differs, and bronze loads use replaceWhere on
_source_file so re-runs don't duplicate.
"""

from __future__ import annotations

import hashlib
import json
import os
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

import requests

DEFAULT_CATALOG = os.environ.get("MOTO_CATALOG", "moto_accidents")
LANDING_ROOT = os.environ.get(
    "MOTO_LANDING_ROOT", f"/Volumes/{DEFAULT_CATALOG}/landing/raw"
)
USER_AGENT = "moto-accidents-pipeline/0.1 (research; contact repo owner)"


@dataclass
class LandedFile:
    country: str
    dataset: str
    year: int
    path: str
    url: str
    sha256: str
    downloaded_at: str


def _session() -> requests.Session:
    s = requests.Session()
    s.headers["User-Agent"] = USER_AGENT
    return s


def land_file(
    country: str, dataset: str, year: int, url: str, filename: str | None = None
) -> LandedFile:
    filename = filename or url.rsplit("/", 1)[-1].split("?")[0]
    target_dir = Path(LANDING_ROOT) / country / dataset / str(year)
    target_dir.mkdir(parents=True, exist_ok=True)
    target = target_dir / filename
    meta_path = target.with_suffix(target.suffix + ".meta.json")

    with _session() as s:
        head = s.head(url, allow_redirects=True, timeout=60)
        remote_sig = head.headers.get("ETag") or head.headers.get("Content-Length")
        if target.exists() and meta_path.exists():
            meta = json.loads(meta_path.read_text())
            if remote_sig and meta.get("remote_sig") == remote_sig:
                return LandedFile(country, dataset, year, str(target), url,
                                  meta["sha256"], meta["downloaded_at"])
        digest = hashlib.sha256()
        with s.get(url, stream=True, timeout=600) as r:
            r.raise_for_status()
            with open(target, "wb") as fh:
                for chunk in r.iter_content(chunk_size=1 << 20):
                    fh.write(chunk)
                    digest.update(chunk)

    landed = LandedFile(
        country, dataset, year, str(target), url,
        digest.hexdigest(), datetime.now(timezone.utc).isoformat(),
    )
    meta_path.write_text(json.dumps({
        "url": url, "sha256": landed.sha256,
        "downloaded_at": landed.downloaded_at, "remote_sig": remote_sig,
    }))
    return landed


def load_bronze_csv(spark, landed: LandedFile, table: str, *, sep: str = ",",
                    encoding: str = "UTF-8") -> None:
    """Load one landed CSV into bronze.<table>, all columns as string, with lineage."""
    from pyspark.sql import functions as F

    df = (
        spark.read.option("header", True).option("sep", sep)
        .option("encoding", encoding).option("multiLine", True)
        .csv(landed.path)
    )
    df = (
        df.withColumn("_source_file", F.lit(landed.path))
          .withColumn("_source_url", F.lit(landed.url))
          .withColumn("_source_year", F.lit(landed.year))
          .withColumn("_ingested_at", F.current_timestamp())
    )
    full_name = f"{DEFAULT_CATALOG}.bronze.{table}"
    (
        df.write.format("delta").mode("overwrite")
        .option("replaceWhere", f"_source_file = '{landed.path}'")
        .option("mergeSchema", "true")  # bronze tolerates additive source drift
        .saveAsTable(full_name)
    )
