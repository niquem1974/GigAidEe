/* Example sources. Replace {{project}} / {{dataset}} tokens.
   MERGE keeps this re-runnable. */

MERGE `{{project}}.{{dataset}}.sim_source_config` T
USING (
  -- GA4 web ecommerce sample: date sharded export
  SELECT
    'ga4_sample' AS source_id,
    'bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*' AS source_table,
    'SUFFIX' AS shard_mode, '%Y%m%d' AS suffix_format, CAST(NULL AS STRING) AS date_expr,
    ['user_pseudo_id', 'event_timestamp', 'event_name'] AS key_columns,
    '{{project}}.{{dataset}}.landing_ga4_events' AS landing_table,
    DATE '2020-11-01' AS start_date, DATE '2021-01-31' AS end_date,
    1 AS latency_days, 6 AS load_hour_utc, 0.02 AS late_pct, 2 AS late_lag_days, TRUE AS is_active
  UNION ALL
  -- Non GA4 source, partitioned by a date column (proves source agnostic)
  SELECT
    'thelook_orders',
    'bigquery-public-data.thelook_ecommerce.orders',
    'COLUMN', NULL, 'DATE(created_at)',
    ['order_id'],
    '{{project}}.{{dataset}}.landing_thelook_orders',
    DATE '2024-01-01', DATE '2024-01-31',
    1, 2, 0.05, 3, TRUE
) S
ON T.source_id = S.source_id
WHEN MATCHED THEN UPDATE SET
  source_table = S.source_table, shard_mode = S.shard_mode, suffix_format = S.suffix_format,
  date_expr = S.date_expr, key_columns = S.key_columns, landing_table = S.landing_table,
  start_date = S.start_date, end_date = S.end_date, latency_days = S.latency_days,
  load_hour_utc = S.load_hour_utc, late_pct = S.late_pct, late_lag_days = S.late_lag_days,
  is_active = S.is_active
WHEN NOT MATCHED THEN INSERT ROW;
