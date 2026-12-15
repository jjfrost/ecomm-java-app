-- Extract artifact: created by constraint payment_attempts_pkey in ECOMM\TABLE\PAYMENT_ATTEMPTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX payment_attempts_pkey ON ecomm.payment_attempts USING btree (payment_attempt_id);
