CREATE INDEX inventory_reservations_order_status_idx
    ON ECOMM.inventory_reservations (order_id, status) TABLESPACE USERS;
