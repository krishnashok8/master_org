-- Easy 001: active subscribers by plan
SELECT  plan_code,
        COUNT(*) AS subscribers
FROM    subscription
WHERE   status = 'ACTIVE'
GROUP BY plan_code
ORDER BY subscribers DESC;
