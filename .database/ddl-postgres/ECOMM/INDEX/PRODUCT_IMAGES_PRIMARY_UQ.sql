CREATE UNIQUE INDEX product_images_primary_uq ON ecomm.product_images USING btree (product_id) WHERE (is_primary = 'Y'::bpchar);
