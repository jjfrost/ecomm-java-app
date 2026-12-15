-- Extract artifact: created by constraint product_bundle_items_bundle_product_key in ECOMM\TABLE\PRODUCT_BUNDLE_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_bundle_items_bundle_product_key ON ecomm.product_bundle_items USING btree (bundle_id, product_id);
