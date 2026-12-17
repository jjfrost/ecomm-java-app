CREATE INDEX product_images_product_sort_idx
    ON ECOMM.product_images (product_id, is_primary DESC, sort_order, image_id) TABLESPACE USERS;
