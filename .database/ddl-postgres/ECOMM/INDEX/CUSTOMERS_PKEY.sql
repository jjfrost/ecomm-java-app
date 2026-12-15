-- Extract artifact: created by constraint customers_pkey in ECOMM\TABLE\CUSTOMERS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX customers_pkey ON ecomm.customers USING btree (customer_id);
