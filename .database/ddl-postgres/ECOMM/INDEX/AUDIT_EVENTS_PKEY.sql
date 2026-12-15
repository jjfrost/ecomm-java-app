-- Extract artifact: created by constraint audit_events_pkey in ECOMM\TABLE\AUDIT_EVENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX audit_events_pkey ON ecomm.audit_events USING btree (audit_event_id);
