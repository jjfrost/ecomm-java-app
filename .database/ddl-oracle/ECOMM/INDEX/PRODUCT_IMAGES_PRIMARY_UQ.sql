CREATE UNIQUE INDEX product_images_primary_uq
    ON ECOMM.product_images (
        CASE WHEN is_primary = 'Y' THEN product_id END
    ) TABLESPACE USERS;
