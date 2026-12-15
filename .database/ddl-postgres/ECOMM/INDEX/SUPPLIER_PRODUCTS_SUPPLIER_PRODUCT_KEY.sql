-- Extract artifact: created by constraint supplier_products_supplier_product_key in ECOMM\TABLE\SUPPLIER_PRODUCTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX supplier_products_supplier_product_key ON ecomm.supplier_products USING btree (supplier_id, product_id);
