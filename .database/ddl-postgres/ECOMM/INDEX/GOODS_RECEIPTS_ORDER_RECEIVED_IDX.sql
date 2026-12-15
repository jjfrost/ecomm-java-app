CREATE INDEX goods_receipts_order_received_idx ON ecomm.goods_receipts USING btree (purchase_order_id, received_at, goods_receipt_id);
