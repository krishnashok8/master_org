-- Streaming media core schema (Snowflake)

CREATE OR REPLACE TABLE plan (
    plan_code     STRING        NOT NULL PRIMARY KEY,
    plan_name     STRING        NOT NULL,
    monthly_amt   NUMBER(10,2)  NOT NULL,
    currency      STRING(3)     NOT NULL,
    streams_max   NUMBER(2)     NOT NULL DEFAULT 1,
    is_ad_free    BOOLEAN       NOT NULL DEFAULT FALSE
);

CREATE OR REPLACE TABLE subscriber (
    subscriber_id   STRING        NOT NULL PRIMARY KEY,
    email           STRING        NOT NULL UNIQUE,
    plan_code       STRING        NOT NULL,
    status          STRING        NOT NULL DEFAULT 'ACTIVE',
    signup_dt       DATE          NOT NULL,
    country         STRING(2)     NOT NULL,
    last_login_ts   TIMESTAMP_NTZ NULL,
    created_ts      TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
)
CLUSTER BY (signup_dt);

CREATE OR REPLACE TABLE subscription (
    subscription_id STRING        NOT NULL PRIMARY KEY,
    subscriber_id   STRING        NOT NULL,
    plan_code       STRING        NOT NULL,
    status          STRING        NOT NULL,
    started_dt      DATE          NOT NULL,
    cancelled_dt    DATE          NULL,
    next_renew_dt   DATE          NULL
);

CREATE OR REPLACE TABLE content (
    content_id    STRING        NOT NULL PRIMARY KEY,
    title         STRING        NOT NULL,
    kind          STRING        NOT NULL,         -- MOVIE / SERIES_EP / DOC / SHORT
    genre         STRING        NULL,
    language      STRING(8)     NULL,
    runtime_sec   NUMBER(8)     NULL,
    release_dt    DATE          NULL,
    metadata      VARIANT       NULL
);

CREATE OR REPLACE TABLE rights_window (
    rights_id     STRING        PRIMARY KEY,
    content_id    STRING        NOT NULL REFERENCES content(content_id),
    country       STRING(2)     NOT NULL,
    device_class  STRING        NOT NULL,
    license_kind  STRING        NOT NULL,
    start_dt      DATE          NOT NULL,
    end_dt        DATE          NOT NULL
);

-- View session: VARIANT player_events for downstream LATERAL FLATTEN
CREATE OR REPLACE TABLE view_session (
    session_id      STRING        NOT NULL PRIMARY KEY,
    subscriber_id   STRING        NOT NULL,
    content_id      STRING        NOT NULL,
    device_id       STRING        NULL,
    session_start   TIMESTAMP_NTZ NOT NULL,
    session_end     TIMESTAMP_NTZ NULL,
    watch_seconds   NUMBER(10)    NOT NULL DEFAULT 0,
    completion_pct  NUMBER(5,4)   NOT NULL DEFAULT 0,
    quality_max     STRING        NULL,
    player_events   VARIANT       NULL
)
CLUSTER BY (DATE_TRUNC('day', session_start), subscriber_id);

CREATE OR REPLACE TABLE ad_impression (
    impression_id   STRING        NOT NULL PRIMARY KEY,
    user_id         STRING        NOT NULL,
    campaign_id     STRING        NOT NULL,
    creative_id     STRING        NOT NULL,
    impression_ts   TIMESTAMP_NTZ NOT NULL,
    geo             STRING(2)     NULL,
    device_class    STRING        NULL,
    cpm_bid         NUMBER(8,4)   NULL,
    served_in_session STRING      NULL
)
CLUSTER BY (DATE_TRUNC('day', impression_ts));
