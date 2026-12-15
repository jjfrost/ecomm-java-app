-- Extract artifact: created by constraint payments_pkey in ECOMM\TABLE\PAYMENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX payments_pkey ON ecomm.payments USING btree (payment_id);
