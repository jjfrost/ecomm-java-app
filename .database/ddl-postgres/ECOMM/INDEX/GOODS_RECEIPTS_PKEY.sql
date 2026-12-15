-- Extract artifact: created by constraint goods_receipts_pkey in ECOMM\TABLE\GOODS_RECEIPTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX goods_receipts_pkey ON ecomm.goods_receipts USING btree (goods_receipt_id);
