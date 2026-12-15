CREATE INDEX stock_movements_inventory_created_idx ON ecomm.stock_movements USING btree (inventory_id, created_at DESC, movement_id DESC);
