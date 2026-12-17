CREATE INDEX purchase_orders_supplier_status_idx
    ON ECOMM.purchase_orders (supplier_id, purchase_order_status) TABLESPACE USERS;
