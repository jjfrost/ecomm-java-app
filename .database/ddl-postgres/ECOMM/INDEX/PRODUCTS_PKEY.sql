-- Extract artifact: created by constraint products_pkey in ECOMM\TABLE\PRODUCTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX products_pkey ON ecomm.products USING btree (product_id);
