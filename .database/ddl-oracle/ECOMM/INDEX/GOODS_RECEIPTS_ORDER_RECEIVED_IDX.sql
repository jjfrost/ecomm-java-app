CREATE INDEX goods_receipts_order_received_idx
    ON ECOMM.goods_receipts (
        purchase_order_id,
        received_at,
        goods_receipt_id
    ) TABLESPACE USERS;
