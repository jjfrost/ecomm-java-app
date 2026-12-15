CREATE INDEX order_status_history_order_changed_idx ON ecomm.order_status_history USING btree (order_id, changed_at DESC, history_id DESC);
