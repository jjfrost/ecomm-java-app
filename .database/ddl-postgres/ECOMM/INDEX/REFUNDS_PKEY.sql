-- Extract artifact: created by constraint refunds_pkey in ECOMM\TABLE\REFUNDS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX refunds_pkey ON ecomm.refunds USING btree (refund_id);
