-- Extract artifact: created by constraint goods_receipts_reference_key in ECOMM\TABLE\GOODS_RECEIPTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX goods_receipts_reference_key ON ecomm.goods_receipts USING btree (receipt_reference);
