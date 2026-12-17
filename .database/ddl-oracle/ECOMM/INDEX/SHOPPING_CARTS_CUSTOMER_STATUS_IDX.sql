CREATE INDEX shopping_carts_customer_status_idx
    ON ECOMM.shopping_carts (customer_id, status) TABLESPACE USERS;
