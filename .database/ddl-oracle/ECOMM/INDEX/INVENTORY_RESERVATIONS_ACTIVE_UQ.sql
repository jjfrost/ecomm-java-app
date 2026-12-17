CREATE UNIQUE INDEX inventory_reservations_active_uq
    ON ECOMM.inventory_reservations (
        CASE WHEN status = 'ACTIVE' THEN inventory_id END,
        CASE WHEN status = 'ACTIVE' THEN order_id END
    ) TABLESPACE USERS;
