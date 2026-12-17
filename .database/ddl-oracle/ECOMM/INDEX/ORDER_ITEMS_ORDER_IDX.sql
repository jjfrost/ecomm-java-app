CREATE INDEX order_items_order_idx
    ON ECOMM.order_items (order_id, order_item_id) TABLESPACE USERS;
