CREATE UNIQUE INDEX products_sku_ci_uq
    ON ECOMM.products (UPPER(sku)) TABLESPACE USERS;
