CREATE INDEX orders_customer_date_idx
    ON ECOMM.orders (customer_id, order_date DESC) TABLESPACE USERS;
