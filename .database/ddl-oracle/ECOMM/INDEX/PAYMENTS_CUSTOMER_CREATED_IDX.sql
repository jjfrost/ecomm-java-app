CREATE INDEX payments_customer_created_idx
    ON ECOMM.payments (customer_id, created_at DESC) TABLESPACE USERS;
