CREATE UNIQUE INDEX inventory_reservations_active_uq ON ecomm.inventory_reservations USING btree (inventory_id, order_id) WHERE ((status)::text = 'ACTIVE'::text);
