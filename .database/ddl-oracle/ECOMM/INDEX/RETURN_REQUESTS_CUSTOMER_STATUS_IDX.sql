CREATE INDEX return_requests_customer_status_idx
    ON ECOMM.return_requests (customer_id, return_status) TABLESPACE USERS;
