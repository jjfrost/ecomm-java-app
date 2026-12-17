CREATE INDEX return_requests_order_status_idx
    ON ECOMM.return_requests (order_id, return_status) TABLESPACE USERS;
