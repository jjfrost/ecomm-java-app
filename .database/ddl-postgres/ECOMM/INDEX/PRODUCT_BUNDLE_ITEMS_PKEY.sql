-- Extract artifact: created by constraint product_bundle_items_pkey in ECOMM\TABLE\PRODUCT_BUNDLE_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_bundle_items_pkey ON ecomm.product_bundle_items USING btree (bundle_item_id);
