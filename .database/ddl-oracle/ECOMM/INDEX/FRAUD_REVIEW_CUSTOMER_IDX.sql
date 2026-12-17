CREATE INDEX fraud_review_customer_idx
    ON ECOMM.fraud_review_queue (customer_id, review_status) TABLESPACE USERS;
