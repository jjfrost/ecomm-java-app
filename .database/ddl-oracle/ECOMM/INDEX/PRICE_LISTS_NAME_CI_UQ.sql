CREATE UNIQUE INDEX price_lists_name_ci_uq
    ON ECOMM.price_lists (upper(name)) TABLESPACE USERS;
