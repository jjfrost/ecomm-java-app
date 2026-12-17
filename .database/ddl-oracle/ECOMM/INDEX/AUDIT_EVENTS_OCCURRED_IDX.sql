CREATE INDEX audit_events_occurred_idx
    ON ECOMM.audit_events (occurred_at DESC, audit_event_id DESC) TABLESPACE USERS;
