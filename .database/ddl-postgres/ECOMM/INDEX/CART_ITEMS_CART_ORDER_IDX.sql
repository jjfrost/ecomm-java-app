CREATE INDEX cart_items_cart_order_idx ON ecomm.cart_items USING btree (cart_id, cart_item_id);
