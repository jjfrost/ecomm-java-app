CREATE INDEX purchase_order_items_order_order_idx ON ecomm.purchase_order_items USING btree (purchase_order_id, purchase_order_item_id);
