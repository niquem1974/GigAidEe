-- Run one simulated day (call repeatedly from your framework/scheduler)
CALL `{{project}}.{{dataset}}.sp_sim_ingest`('ga4_sample');

-- Run log
SELECT * FROM `{{project}}.{{dataset}}.sim_run_log`
ORDER BY started_ts DESC LIMIT 20;

-- What landed, per load date
SELECT _load_date, _is_late, COUNT(*) AS row_count
FROM `{{project}}.{{dataset}}.landing_ga4_events`
GROUP BY 1, 2 ORDER BY 1, 2;

-- Reset a source to start again
-- CALL `{{project}}.{{dataset}}.sp_sim_reset`('ga4_sample');
