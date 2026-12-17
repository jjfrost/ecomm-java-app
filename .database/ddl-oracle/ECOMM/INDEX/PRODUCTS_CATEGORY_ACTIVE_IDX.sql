CREATE INDEX products_category_active_idx
    ON ECOMM.products (category_id, is_active, name) TABLESPACE USERS;
