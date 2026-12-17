CREATE INDEX orders_status_date_idx
    ON ECOMM.orders (status, order_date) TABLESPACE USERS;
