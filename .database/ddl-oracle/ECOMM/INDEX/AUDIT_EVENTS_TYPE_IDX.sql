CREATE INDEX audit_events_type_idx
    ON ECOMM.audit_events (upper(event_type), occurred_at DESC) TABLESPACE USERS;
