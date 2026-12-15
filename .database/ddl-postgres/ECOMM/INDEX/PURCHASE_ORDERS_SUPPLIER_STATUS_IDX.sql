CREATE INDEX purchase_orders_supplier_status_idx ON ecomm.purchase_orders USING btree (supplier_id, purchase_order_status);
