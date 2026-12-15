CREATE UNIQUE INDEX product_bundles_name_ci_uq ON ecomm.product_bundles USING btree (upper((bundle_name)::text));
