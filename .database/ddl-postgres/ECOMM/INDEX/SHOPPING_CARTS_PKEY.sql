-- Extract artifact: created by constraint shopping_carts_pkey in ECOMM\TABLE\SHOPPING_CARTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX shopping_carts_pkey ON ecomm.shopping_carts USING btree (cart_id);
