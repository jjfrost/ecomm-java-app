CREATE INDEX customers_active_name_idx
    ON ECOMM.customers (is_active, name, customer_id) TABLESPACE USERS;
