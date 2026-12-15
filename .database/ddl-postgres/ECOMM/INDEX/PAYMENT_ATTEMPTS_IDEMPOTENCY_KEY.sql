-- Extract artifact: created by constraint payment_attempts_idempotency_key in ECOMM\TABLE\PAYMENT_ATTEMPTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX payment_attempts_idempotency_key ON ecomm.payment_attempts USING btree (idempotency_key);
