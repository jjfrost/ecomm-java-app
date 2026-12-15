CREATE TABLE "ecomm"."audit_events" (
    "audit_event_id" bigint NOT NULL,
    "event_type" character varying(80) NOT NULL,
    "entity_type" character varying(80) NOT NULL,
    "entity_id" character varying(100) NOT NULL,
    "actor" character varying(200) NOT NULL,
    "correlation_id" character varying(100),
    "event_payload" text,
    "source_ip" character varying(64),
    "occurred_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."audit_events"
    ADD CONSTRAINT "audit_events_pkey" PRIMARY KEY (audit_event_id);
