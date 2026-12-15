-- Extract artifact: created by constraint product_images_pkey in ECOMM\TABLE\PRODUCT_IMAGES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_images_pkey ON ecomm.product_images USING btree (image_id);
