CREATE INDEX audit_events_entity_idx
    ON ECOMM.audit_events (
        upper(entity_type),
        entity_id,
        occurred_at DESC
    ) TABLESPACE USERS;
