CREATE INDEX audit_events_entity_idx ON ecomm.audit_events USING btree (upper((entity_type)::text), entity_id, occurred_at DESC);
