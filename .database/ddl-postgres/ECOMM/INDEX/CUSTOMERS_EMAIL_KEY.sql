-- Extract artifact: created by constraint customers_email_key in ECOMM\TABLE\CUSTOMERS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX customers_email_key ON ecomm.customers USING btree (email);
