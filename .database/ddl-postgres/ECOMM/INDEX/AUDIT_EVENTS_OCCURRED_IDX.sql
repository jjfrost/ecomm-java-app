CREATE INDEX audit_events_occurred_idx ON ecomm.audit_events USING btree (occurred_at DESC, audit_event_id DESC);
