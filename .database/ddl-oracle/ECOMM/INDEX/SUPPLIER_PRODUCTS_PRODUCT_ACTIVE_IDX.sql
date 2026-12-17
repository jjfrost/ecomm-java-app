CREATE INDEX supplier_products_product_active_idx
    ON ECOMM.supplier_products (product_id, active_flag) TABLESPACE USERS;
