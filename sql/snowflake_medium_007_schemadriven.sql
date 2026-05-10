-- Medium 007 (schema-driven): MRR / churn input — subscriber + plan + invoice + payment 90d
WITH plan_p AS (
    SELECT plan_code, monthly_amt, currency FROM plan
),
inv_90 AS (
    SELECT subscriber_id, SUM(amount_due) AS billed_90d, COUNT(*) AS invs_90d
    FROM   invoice WHERE bill_dt >= DATEADD(day, -90, CURRENT_DATE)
    GROUP BY subscriber_id
),
pay_90 AS (
    SELECT subscriber_id, SUM(amount) AS paid_90d, COUNT(*) AS pays_90d,
           SUM(CASE WHEN result='FAIL' THEN 1 ELSE 0 END) AS failures_90d
    FROM   payment WHERE attempt_ts >= DATEADD(day, -90, CURRENT_TIMESTAMP)
    GROUP BY subscriber_id
)
SELECT  s.subscriber_id,
        s.plan_code,
        p.monthly_amt,
        p.currency,
        DATEDIFF(day, s.signup_dt, CURRENT_DATE) AS tenure_days,
        i.billed_90d,
        i.invs_90d,
        py.paid_90d,
        py.pays_90d,
        py.failures_90d,
        CASE WHEN i.billed_90d > 0
             THEN py.paid_90d * 100.0 / i.billed_90d END AS collection_pct,
        s.status
FROM    subscriber s
JOIN    plan_p     p  ON p.plan_code     = s.plan_code
LEFT JOIN inv_90   i  ON i.subscriber_id = s.subscriber_id
LEFT JOIN pay_90   py ON py.subscriber_id= s.subscriber_id
WHERE   s.signup_dt < CURRENT_DATE
ORDER BY collection_pct ASC NULLS FIRST;
