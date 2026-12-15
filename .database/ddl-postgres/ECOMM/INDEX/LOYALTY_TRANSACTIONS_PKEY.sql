-- Extract artifact: created by constraint loyalty_transactions_pkey in ECOMM\TABLE\LOYALTY_TRANSACTIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX loyalty_transactions_pkey ON ecomm.loyalty_transactions USING btree (loyalty_transaction_id);
