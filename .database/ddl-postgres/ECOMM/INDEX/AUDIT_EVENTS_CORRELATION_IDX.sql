CREATE INDEX audit_events_correlation_idx ON ecomm.audit_events USING btree (correlation_id) WHERE (correlation_id IS NOT NULL);
