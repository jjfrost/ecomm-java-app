CREATE INDEX inventory_reservations_inventory_status_idx ON ecomm.inventory_reservations USING btree (inventory_id, status);
