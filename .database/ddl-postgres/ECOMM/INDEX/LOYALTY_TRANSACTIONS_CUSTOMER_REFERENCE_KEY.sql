-- Extract artifact: created by constraint loyalty_transactions_customer_reference_key in ECOMM\TABLE\LOYALTY_TRANSACTIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX loyalty_transactions_customer_reference_key ON ecomm.loyalty_transactions USING btree (customer_id, external_reference);
