-- Extract artifact: created by constraint loyalty_accounts_customer_key in ECOMM\TABLE\LOYALTY_ACCOUNTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX loyalty_accounts_customer_key ON ecomm.loyalty_accounts USING btree (customer_id);
