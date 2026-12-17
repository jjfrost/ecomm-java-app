CREATE INDEX inventory_location_idx
    ON ECOMM.inventory (UPPER(location)) TABLESPACE USERS;
