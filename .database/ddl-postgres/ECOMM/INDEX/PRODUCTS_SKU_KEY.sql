-- Extract artifact: created by constraint products_sku_key in ECOMM\TABLE\PRODUCTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX products_sku_key ON ecomm.products USING btree (sku);
