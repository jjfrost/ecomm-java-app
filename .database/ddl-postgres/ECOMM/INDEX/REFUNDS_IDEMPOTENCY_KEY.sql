-- Extract artifact: created by constraint refunds_idempotency_key in ECOMM\TABLE\REFUNDS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX refunds_idempotency_key ON ecomm.refunds USING btree (idempotency_key);
