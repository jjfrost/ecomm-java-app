CREATE INDEX order_items_product_idx
    ON ECOMM.order_items (product_id) TABLESPACE USERS;
