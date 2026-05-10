-- Medium 004 (schema-driven): subscriber engagement scorecard 30d
SELECT  s.subscriber_id,
        s.email,
        s.plan_code,
        s.signup_dt,
        COUNT(DISTINCT v.session_id)                                     AS sessions_30d,
        SUM(v.watch_seconds) / 3600.0                                    AS hours_30d,
        COUNT(DISTINCT v.content_id)                                     AS unique_titles_30d,
        COUNT(DISTINCT DATE(v.session_start))                            AS active_days_30d,
        SUM(CASE WHEN v.completion_pct >= 0.9 THEN 1 ELSE 0 END)         AS completed,
        AVG(v.completion_pct)                                            AS avg_completion
FROM    subscriber  s
LEFT JOIN view_session v ON v.subscriber_id = s.subscriber_id
                          AND v.session_start >= DATEADD(day, -30, CURRENT_TIMESTAMP)
WHERE   s.status = 'ACTIVE'
GROUP BY s.subscriber_id, s.email, s.plan_code, s.signup_dt
HAVING  sessions_30d > 0
ORDER BY hours_30d DESC;
