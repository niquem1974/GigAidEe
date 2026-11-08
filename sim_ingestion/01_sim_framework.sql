/* =====================================================================
   Simulated ingestion harness: parameter driven, source agnostic
   ---------------------------------------------------------------------
   Replays a static BigQuery source one day at a time, as if each day's
   data arrived on (event date + latency). Optionally holds back a share
   of rows and releases them N days later, to test late arrivals and dedup.

   Tokens to replace before running:
     {{project}}  target GCP project (e.g. your BigQuery Sandbox project)
     {{dataset}}  control dataset for config, clock, log and procedures
   ===================================================================== */

CREATE SCHEMA IF NOT EXISTS `{{project}}.{{dataset}}`;

-- ---------------------------------------------------------------------
-- 1. Source config: one row per source
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `{{project}}.{{dataset}}.sim_source_config` (
  source_id      STRING  NOT NULL,  -- unique name, e.g. 'ga4_sample'
  source_table   STRING  NOT NULL,  -- fully qualified; wildcard allowed for SUFFIX mode
  shard_mode     STRING  NOT NULL,  -- 'SUFFIX' (date sharded) | 'COLUMN' (date column)
  suffix_format  STRING,            -- SUFFIX mode, e.g. '%Y%m%d'
  date_expr      STRING,            -- COLUMN mode, SQL returning DATE, e.g. 'DATE(created_at)'
  key_columns    ARRAY<STRING>,     -- dedup key; empty = whole row hash
  landing_table  STRING  NOT NULL,  -- fully qualified target
  start_date     DATE    NOT NULL,
  end_date       DATE    NOT NULL,
  latency_days   INT64   NOT NULL,  -- 1 = lands next day (GA4 daily export behaviour)
  load_hour_utc  INT64   NOT NULL,  -- simulated load hour on the load day
  late_pct       FLOAT64 NOT NULL,  -- 0.02 = 2% of rows arrive late; 0 = off
  late_lag_days  INT64   NOT NULL,  -- how many days late those rows arrive
  is_active      BOOL    NOT NULL
);

-- 2. Simulated clock: one row per source
CREATE TABLE IF NOT EXISTS `{{project}}.{{dataset}}.sim_clock` (
  source_id   STRING NOT NULL,
  sim_date    DATE   NOT NULL,
  updated_ts  TIMESTAMP
);

-- 3. Run log
CREATE TABLE IF NOT EXISTS `{{project}}.{{dataset}}.sim_run_log` (
  run_id         STRING,
  source_id      STRING,
  sim_date       DATE,
  load_date      DATE,
  rows_on_time   INT64,
  rows_late      INT64,
  status         STRING,
  error_message  STRING,
  started_ts     TIMESTAMP,
  finished_ts    TIMESTAMP
)
PARTITION BY DATE(started_ts);

-- ---------------------------------------------------------------------
-- 4. sp_sim_ingest: run ONE simulated day for a source, then advance clock.
--    Idempotent per load date: a re-run replaces that load date's rows.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE `{{project}}.{{dataset}}.sp_sim_ingest`(IN p_source_id STRING)
BEGIN
  DECLARE cfg DEFAULT (
    SELECT AS STRUCT * FROM `{{project}}.{{dataset}}.sim_source_config`
    WHERE source_id = p_source_id AND is_active);
  DECLARE d DATE DEFAULT (
    SELECT sim_date FROM `{{project}}.{{dataset}}.sim_clock` WHERE source_id = p_source_id);
  DECLARE run_id     STRING DEFAULT GENERATE_UUID();
  DECLARE started_ts TIMESTAMP DEFAULT CURRENT_TIMESTAMP();
  DECLARE load_d DATE;
  DECLARE load_ts TIMESTAMP;
  DECLARE late_src_d DATE;
  DECLARE late_bp INT64;
  DECLARE key_hash STRING;
  DECLARE date_filter STRING;
  DECLARE insert_sql STRING;
  DECLARE n_on_time INT64 DEFAULT 0;
  DECLARE n_late INT64 DEFAULT 0;

  IF cfg IS NULL THEN
    RAISE USING MESSAGE = FORMAT('No active config for source_id %s', p_source_id);
  END IF;
  IF cfg.shard_mode NOT IN ('SUFFIX', 'COLUMN') THEN
    RAISE USING MESSAGE = FORMAT('Invalid shard_mode %s', cfg.shard_mode);
  END IF;

  -- First run: start the clock
  IF d IS NULL THEN
    SET d = cfg.start_date;
    INSERT INTO `{{project}}.{{dataset}}.sim_clock` VALUES (p_source_id, d, CURRENT_TIMESTAMP());
  END IF;

  -- Runs on past end_date only to release the remaining late rows
  IF d > DATE_ADD(cfg.end_date, INTERVAL cfg.late_lag_days DAY) THEN
    SELECT FORMAT('Replay complete for %s', p_source_id) AS status;
    RETURN;
  END IF;

  SET load_d     = DATE_ADD(d, INTERVAL cfg.latency_days DAY);
  SET load_ts    = TIMESTAMP_ADD(TIMESTAMP(load_d, 'UTC'), INTERVAL cfg.load_hour_utc HOUR);
  SET late_src_d = DATE_SUB(d, INTERVAL cfg.late_lag_days DAY);
  SET late_bp    = CAST(ROUND(cfg.late_pct * 10000) AS INT64);

  -- Deterministic bucket 0..9999 per row, from the key columns
  SET key_hash = FORMAT(
    'MOD(ABS(FARM_FINGERPRINT(TO_JSON_STRING(%s))), 10000)',
    IF(COALESCE(ARRAY_LENGTH(cfg.key_columns), 0) = 0,
       'src',
       FORMAT('STRUCT(%s)', ARRAY_TO_STRING(cfg.key_columns, ', '))));

  SET date_filter = IF(cfg.shard_mode = 'SUFFIX',
    FORMAT("_TABLE_SUFFIX = FORMAT_DATE('%s', @src_d)", cfg.suffix_format),
    FORMAT('%s = @src_d', cfg.date_expr));

  BEGIN
    -- Landing table: source schema plus load metadata
    EXECUTE IMMEDIATE FORMAT("""
      CREATE TABLE IF NOT EXISTS `%s`
      PARTITION BY _load_date
      AS SELECT src.*,
                '' AS _source_id, CURRENT_TIMESTAMP() AS _load_ts,
                CURRENT_DATE() AS _load_date, FALSE AS _is_late, '' AS _run_id
      FROM `%s` AS src WHERE FALSE""",
      cfg.landing_table, cfg.source_table);

    -- Idempotency: clear anything already loaded for this load date
    EXECUTE IMMEDIATE FORMAT(
      'DELETE FROM `%s` WHERE _load_date = @load_d AND _source_id = @sid',
      cfg.landing_table)
    USING load_d AS load_d, p_source_id AS sid;

    -- One template serves both on-time and late rows
    SET insert_sql = FORMAT("""
      INSERT INTO `%s`
      SELECT src.*, @sid, @load_ts, @load_d, @is_late, @run_id
      FROM `%s` AS src
      WHERE %s
        AND (%s < @late_bp) = @is_late""",
      cfg.landing_table, cfg.source_table, date_filter, key_hash);

    -- On-time rows for day d
    IF d <= cfg.end_date THEN
      EXECUTE IMMEDIATE insert_sql
      USING p_source_id AS sid, load_ts AS load_ts, load_d AS load_d,
            FALSE AS is_late, run_id AS run_id, d AS src_d, late_bp AS late_bp;
      SET n_on_time = @@row_count;
    END IF;

    -- Late rows held back from day d - late_lag_days
    IF late_bp > 0 AND late_src_d BETWEEN cfg.start_date AND cfg.end_date THEN
      EXECUTE IMMEDIATE insert_sql
      USING p_source_id AS sid, load_ts AS load_ts, load_d AS load_d,
            TRUE AS is_late, run_id AS run_id, late_src_d AS src_d, late_bp AS late_bp;
      SET n_late = @@row_count;
    END IF;

    UPDATE `{{project}}.{{dataset}}.sim_clock`
    SET sim_date = DATE_ADD(d, INTERVAL 1 DAY), updated_ts = CURRENT_TIMESTAMP()
    WHERE source_id = p_source_id;

    INSERT INTO `{{project}}.{{dataset}}.sim_run_log`
    VALUES (run_id, p_source_id, d, load_d, n_on_time, n_late,
            'SUCCEEDED', NULL, started_ts, CURRENT_TIMESTAMP());

  EXCEPTION WHEN ERROR THEN
    INSERT INTO `{{project}}.{{dataset}}.sim_run_log`
    VALUES (run_id, p_source_id, d, load_d, n_on_time, n_late,
            'FAILED', @@error.message, started_ts, CURRENT_TIMESTAMP());
    RAISE USING MESSAGE = @@error.message;
  END;
END;

-- ---------------------------------------------------------------------
-- 5. sp_sim_reset: wipe a source's landed rows and restart its clock
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE `{{project}}.{{dataset}}.sp_sim_reset`(IN p_source_id STRING)
BEGIN
  DECLARE tbl STRING DEFAULT (
    SELECT landing_table FROM `{{project}}.{{dataset}}.sim_source_config`
    WHERE source_id = p_source_id);

  IF tbl IS NULL THEN
    RAISE USING MESSAGE = FORMAT('No config for source_id %s', p_source_id);
  END IF;

  BEGIN
    EXECUTE IMMEDIATE FORMAT('DELETE FROM `%s` WHERE _source_id = @sid', tbl)
    USING p_source_id AS sid;
  EXCEPTION WHEN ERROR THEN
    SELECT 'Landing table not found; nothing to delete' AS info;
  END;

  DELETE FROM `{{project}}.{{dataset}}.sim_clock` WHERE source_id = p_source_id;
END;
