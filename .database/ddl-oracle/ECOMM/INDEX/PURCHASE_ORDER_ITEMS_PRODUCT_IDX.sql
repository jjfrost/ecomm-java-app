CREATE INDEX purchase_order_items_product_idx
    ON ECOMM.purchase_order_items (product_id) TABLESPACE USERS;
