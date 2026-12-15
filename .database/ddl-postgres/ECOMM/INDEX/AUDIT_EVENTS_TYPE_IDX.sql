CREATE INDEX audit_events_type_idx ON ecomm.audit_events USING btree (upper((event_type)::text), occurred_at DESC);
