CREATE INDEX purchase_order_items_order_order_idx
    ON ECOMM.purchase_order_items (
        purchase_order_id,
        purchase_order_item_id
    ) TABLESPACE USERS;
