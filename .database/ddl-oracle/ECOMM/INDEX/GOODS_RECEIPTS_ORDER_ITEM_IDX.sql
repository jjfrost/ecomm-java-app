CREATE INDEX goods_receipts_order_item_idx
    ON ECOMM.goods_receipts (purchase_order_item_id) TABLESPACE USERS;
