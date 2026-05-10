-- Complex 008: title attach rate — co-viewing matrix from same subscriber within 7d
WITH watched AS (
    SELECT DISTINCT subscriber_id, content_id, DATE(session_start) AS view_dt
    FROM   view_session
    WHERE  session_start >= DATEADD(day, -28, CURRENT_TIMESTAMP)
      AND  completion_pct >= 0.6
),
pairs AS (
    SELECT a.content_id AS a_id,
           b.content_id AS b_id,
           COUNT(*)     AS co_views
    FROM   watched a
    JOIN   watched b ON a.subscriber_id = b.subscriber_id
                     AND b.view_dt BETWEEN a.view_dt AND a.view_dt + 7
                     AND a.content_id < b.content_id
    GROUP BY a.content_id, b.content_id
),
viewers AS (
    SELECT content_id, COUNT(DISTINCT subscriber_id) AS viewers FROM watched GROUP BY content_id
)
SELECT  ca.title AS title_a,
        cb.title AS title_b,
        p.co_views,
        v_a.viewers AS viewers_a,
        v_b.viewers AS viewers_b,
        p.co_views * 1.0 / v_a.viewers AS attach_rate
FROM    pairs p
JOIN    viewers v_a ON v_a.content_id = p.a_id
JOIN    viewers v_b ON v_b.content_id = p.b_id
JOIN    content ca ON ca.content_id = p.a_id
JOIN    content cb ON cb.content_id = p.b_id
QUALIFY ROW_NUMBER() OVER (PARTITION BY p.a_id ORDER BY p.co_views DESC) <= 5
ORDER BY p.a_id, p.co_views DESC;
