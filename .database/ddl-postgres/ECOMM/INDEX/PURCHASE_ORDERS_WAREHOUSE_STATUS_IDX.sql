CREATE INDEX purchase_orders_warehouse_status_idx ON ecomm.purchase_orders USING btree (warehouse_id, purchase_order_status);
