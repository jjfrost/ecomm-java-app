CREATE TABLE ECOMM.audit_events (
    audit_event_id NUMBER(19) NOT NULL,
    event_type VARCHAR2(80 CHAR) NOT NULL,
    entity_type VARCHAR2(80 CHAR) NOT NULL,
    entity_id VARCHAR2(100 CHAR) NOT NULL,
    actor VARCHAR2(200 CHAR) NOT NULL,
    correlation_id VARCHAR2(100 CHAR),
    event_payload CLOB,
    source_ip VARCHAR2(64 CHAR),
    occurred_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT audit_events_pkey PRIMARY KEY (audit_event_id)
) TABLESPACE USERS;
