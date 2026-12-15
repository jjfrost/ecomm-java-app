-- Extract artifact: created by constraint cart_items_pkey in ECOMM\TABLE\CART_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX cart_items_pkey ON ecomm.cart_items USING btree (cart_item_id);
