-- Complex 009 (schema-driven): churn risk feature mart
-- joins subscriber + view_session + payment + cs_ticket + nps_response 60d
WITH eng AS (
    SELECT subscriber_id,
           SUM(watch_seconds)/3600.0   AS hours_60d,
           COUNT(DISTINCT DATE(session_start)) AS days_active_60d
    FROM   view_session
    WHERE  session_start >= DATEADD(day, -60, CURRENT_TIMESTAMP)
    GROUP BY subscriber_id
),
fail AS (
    SELECT subscriber_id, COUNT(*) AS pay_fails_60d
    FROM   payment
    WHERE  attempt_ts >= DATEADD(day, -60, CURRENT_TIMESTAMP) AND result='FAIL'
    GROUP BY subscriber_id
),
tick AS (
    SELECT subscriber_id, COUNT(*) AS tickets_60d,
           AVG(satisfaction_score) AS avg_csat
    FROM   cs_ticket
    WHERE  opened_ts >= DATEADD(day, -60, CURRENT_TIMESTAMP)
    GROUP BY subscriber_id
),
nps AS (
    SELECT subscriber_id, MAX(nps_score) AS last_nps
    FROM   nps_response
    WHERE  response_ts >= DATEADD(day, -60, CURRENT_TIMESTAMP)
    GROUP BY subscriber_id
)
SELECT  s.subscriber_id,
        s.plan_code,
        DATEDIFF(day, s.signup_dt, CURRENT_DATE)        AS tenure_days,
        COALESCE(eng.hours_60d, 0)                      AS hours_60d,
        COALESCE(eng.days_active_60d, 0)                AS days_active_60d,
        COALESCE(fail.pay_fails_60d, 0)                 AS pay_fails_60d,
        COALESCE(tick.tickets_60d, 0)                   AS tickets_60d,
        tick.avg_csat,
        nps.last_nps,
        CASE
            WHEN COALESCE(eng.days_active_60d, 0) <= 5
              OR COALESCE(fail.pay_fails_60d, 0) >= 2
              OR (nps.last_nps IS NOT NULL AND nps.last_nps <= 6)
            THEN 'AT_RISK'
            ELSE 'HEALTHY'
        END AS churn_band
FROM    subscriber s
LEFT JOIN eng  ON eng.subscriber_id  = s.subscriber_id
LEFT JOIN fail ON fail.subscriber_id = s.subscriber_id
LEFT JOIN tick ON tick.subscriber_id = s.subscriber_id
LEFT JOIN nps  ON nps.subscriber_id  = s.subscriber_id
WHERE   s.status = 'ACTIVE';
