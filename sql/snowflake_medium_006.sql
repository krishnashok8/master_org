-- Medium 006: top 5 titles per genre yesterday with QUALIFY ROW_NUMBER
SELECT  c.genre,
        c.title,
        COUNT(*) AS views_yday
FROM    view_session v
JOIN    content      c ON c.content_id = v.content_id
WHERE   DATE(v.session_start) = CURRENT_DATE - 1
GROUP BY c.genre, c.title
QUALIFY ROW_NUMBER() OVER (PARTITION BY c.genre ORDER BY COUNT(*) DESC) <= 5
ORDER BY c.genre, views_yday DESC;
