-- Extract artifact: created by constraint loyalty_accounts_pkey in ECOMM\TABLE\LOYALTY_ACCOUNTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX loyalty_accounts_pkey ON ecomm.loyalty_accounts USING btree (loyalty_account_id);
