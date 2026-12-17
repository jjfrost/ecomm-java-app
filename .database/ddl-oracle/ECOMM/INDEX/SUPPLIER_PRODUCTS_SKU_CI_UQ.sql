CREATE UNIQUE INDEX supplier_products_sku_ci_uq
    ON ECOMM.supplier_products (supplier_id, upper(supplier_sku)) TABLESPACE USERS;
