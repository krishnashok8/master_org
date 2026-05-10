-- Billing, customer service, NPS, and analytics-ready datasets

CREATE OR REPLACE TABLE invoice (
    invoice_id     STRING        PRIMARY KEY,
    subscriber_id  STRING        NOT NULL,
    plan_code      STRING        NOT NULL,
    bill_dt        DATE          NOT NULL,
    period_start   DATE          NOT NULL,
    period_end     DATE          NOT NULL,
    amount_due     NUMBER(12,2)  NOT NULL,
    currency       STRING(3)     NOT NULL,
    status         STRING        NOT NULL DEFAULT 'OPEN'
)
CLUSTER BY (bill_dt);

CREATE OR REPLACE TABLE payment (
    payment_id    STRING        PRIMARY KEY,
    invoice_id    STRING        REFERENCES invoice(invoice_id),
    subscriber_id STRING        NOT NULL,
    attempt_ts    TIMESTAMP_NTZ NOT NULL,
    amount        NUMBER(12,2)  NOT NULL,
    network       STRING        NULL,
    result        STRING        NOT NULL,        -- OK / FAIL / PENDING
    failure_code  STRING        NULL
);

CREATE OR REPLACE TABLE cs_ticket (
    ticket_id           STRING        PRIMARY KEY,
    subscriber_id       STRING        NOT NULL,
    opened_ts           TIMESTAMP_NTZ NOT NULL,
    closed_ts           TIMESTAMP_NTZ NULL,
    category            STRING,
    satisfaction_score  NUMBER(2)
);

CREATE OR REPLACE TABLE nps_response (
    nps_id        STRING        PRIMARY KEY,
    subscriber_id STRING        NOT NULL,
    nps_score     NUMBER(2)     NOT NULL,
    response_ts   TIMESTAMP_NTZ NOT NULL,
    comment       STRING,
    app_version   STRING
);

CREATE OR REPLACE TABLE ds_title_daily (
    metric_dt       DATE          NOT NULL,
    content_id      STRING        NOT NULL,
    views           NUMBER(15)    NOT NULL,
    uniques         NUMBER(15)    NOT NULL,
    total_seconds   NUMBER(18)    NOT NULL,
    completes       NUMBER(15)    NOT NULL,
    avg_completion  NUMBER(5,4)   NULL,
    updated_ts      TIMESTAMP_NTZ NOT NULL,
    PRIMARY KEY (metric_dt, content_id)
)
CLUSTER BY (metric_dt);

CREATE OR REPLACE TABLE subscriber_recs_v2 (
    subscriber_id STRING       NOT NULL,
    recommendations VARIANT     NOT NULL,
    refreshed_ts  TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);
