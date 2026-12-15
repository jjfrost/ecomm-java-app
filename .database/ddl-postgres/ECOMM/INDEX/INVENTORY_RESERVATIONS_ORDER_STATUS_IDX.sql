CREATE INDEX inventory_reservations_order_status_idx ON ecomm.inventory_reservations USING btree (order_id, status);
