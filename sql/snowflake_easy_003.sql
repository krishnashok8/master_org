-- Easy 003: ad impression count by campaign last hour
SELECT  campaign_id,
        COUNT(*)             AS impressions,
        COUNT(DISTINCT user_id) AS uniques
FROM    ad_impression
WHERE   impression_ts >= DATEADD(hour, -1, CURRENT_TIMESTAMP)
GROUP BY campaign_id
ORDER BY impressions DESC;
