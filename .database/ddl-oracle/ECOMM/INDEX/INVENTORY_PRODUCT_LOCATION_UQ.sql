CREATE UNIQUE INDEX inventory_product_location_uq
    ON ECOMM.inventory (product_id, UPPER(location)) TABLESPACE USERS;
