CREATE INDEX audit_events_correlation_idx
    ON ECOMM.audit_events (correlation_id) TABLESPACE USERS;
