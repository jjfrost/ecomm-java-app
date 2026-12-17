CREATE INDEX fraud_review_status_queue_idx
    ON ECOMM.fraud_review_queue (review_status, queued_at) TABLESPACE USERS;
