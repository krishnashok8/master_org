-- Complex 010: MERGE — recompute daily title metrics into ds_title_daily
MERGE INTO ds_title_daily t
USING (
    SELECT  DATE(v.session_start) AS metric_dt,
            v.content_id,
            COUNT(*)               AS views,
            COUNT(DISTINCT v.subscriber_id) AS uniques,
            SUM(v.watch_seconds)   AS total_seconds,
            SUM(CASE WHEN v.completion_pct >= 0.9 THEN 1 ELSE 0 END) AS completes,
            AVG(v.completion_pct)  AS avg_completion
    FROM    view_session v
    WHERE   v.session_start >= DATEADD(day, -3, CURRENT_TIMESTAMP)
    GROUP BY DATE(v.session_start), v.content_id
) s
ON  (t.metric_dt = s.metric_dt AND t.content_id = s.content_id)
WHEN MATCHED THEN UPDATE SET
    t.views = s.views, t.uniques = s.uniques,
    t.total_seconds = s.total_seconds, t.completes = s.completes,
    t.avg_completion = s.avg_completion, t.updated_ts = CURRENT_TIMESTAMP
WHEN NOT MATCHED THEN INSERT
    (metric_dt, content_id, views, uniques, total_seconds, completes, avg_completion, updated_ts)
    VALUES
    (s.metric_dt, s.content_id, s.views, s.uniques, s.total_seconds, s.completes, s.avg_completion, CURRENT_TIMESTAMP);
