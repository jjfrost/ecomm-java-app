CREATE INDEX product_images_product_sort_idx ON ecomm.product_images USING btree (product_id, is_primary DESC, sort_order, image_id);
