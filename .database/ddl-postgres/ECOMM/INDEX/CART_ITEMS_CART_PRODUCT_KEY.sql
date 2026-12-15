-- Extract artifact: created by constraint cart_items_cart_product_key in ECOMM\TABLE\CART_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX cart_items_cart_product_key ON ecomm.cart_items USING btree (cart_id, product_id);
