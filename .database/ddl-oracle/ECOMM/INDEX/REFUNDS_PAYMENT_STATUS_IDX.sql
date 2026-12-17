CREATE INDEX refunds_payment_status_idx
    ON ECOMM.refunds (payment_id, refund_status) TABLESPACE USERS;
