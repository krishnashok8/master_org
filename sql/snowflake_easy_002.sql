-- Easy 002: top 20 titles by views yesterday
SELECT  c.title,
        c.kind,
        COUNT(*)            AS views,
        SUM(v.watch_seconds) AS total_seconds
FROM    view_session v
JOIN    content      c ON c.content_id = v.content_id
WHERE   DATE(v.session_start) = CURRENT_DATE - 1
GROUP BY c.title, c.kind
ORDER BY views DESC
LIMIT 20;
