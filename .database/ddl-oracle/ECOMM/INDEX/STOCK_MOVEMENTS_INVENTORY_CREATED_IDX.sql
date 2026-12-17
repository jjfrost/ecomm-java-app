CREATE INDEX stock_movements_inventory_created_idx
    ON ECOMM.stock_movements (inventory_id, created_at DESC, movement_id DESC) TABLESPACE USERS;
