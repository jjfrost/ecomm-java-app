CREATE INDEX cart_items_cart_order_idx
    ON ECOMM.cart_items (cart_id, cart_item_id) TABLESPACE USERS;
