CREATE INDEX inventory_audit_log_inventory_changed_idx ON ecomm.inventory_audit_log USING btree (inventory_id, changed_at DESC, audit_id DESC);
