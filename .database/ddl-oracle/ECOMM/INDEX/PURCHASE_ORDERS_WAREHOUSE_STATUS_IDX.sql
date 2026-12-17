CREATE INDEX purchase_orders_warehouse_status_idx
    ON ECOMM.purchase_orders (warehouse_id, purchase_order_status) TABLESPACE USERS;
