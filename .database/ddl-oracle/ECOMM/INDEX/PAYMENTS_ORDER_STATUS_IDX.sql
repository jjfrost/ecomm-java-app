CREATE INDEX payments_order_status_idx
    ON ECOMM.payments (order_id, payment_status) TABLESPACE USERS;
