-- Extract artifact: created by constraint customer_addresses_pkey in ECOMM\TABLE\CUSTOMER_ADDRESSES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX customer_addresses_pkey ON ecomm.customer_addresses USING btree (address_id);
