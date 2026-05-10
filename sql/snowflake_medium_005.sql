-- Medium 005: parse VARIANT player_event JSON to find buffering events
SELECT  v.session_id,
        v.subscriber_id,
        v.content_id,
        evt.value:event_type::STRING        AS event_type,
        evt.value:ts::TIMESTAMP             AS event_ts,
        evt.value:bandwidth_kbps::NUMBER    AS bw_kbps,
        evt.value:player_state::STRING      AS state
FROM    view_session v,
        LATERAL FLATTEN(input => v.player_events) evt
WHERE   v.session_start >= DATEADD(hour, -2, CURRENT_TIMESTAMP)
  AND   evt.value:event_type::STRING IN ('BUFFER_START','BUFFER_END','ERROR');
