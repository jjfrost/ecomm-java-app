CREATE INDEX inventory_reservations_inventory_status_idx
    ON ECOMM.inventory_reservations (inventory_id, status) TABLESPACE USERS;
