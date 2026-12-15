-- Extract artifact: created by constraint product_bundles_pkey in ECOMM\TABLE\PRODUCT_BUNDLES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_bundles_pkey ON ecomm.product_bundles USING btree (bundle_id);
