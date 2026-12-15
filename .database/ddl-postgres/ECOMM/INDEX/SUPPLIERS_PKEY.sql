-- Extract artifact: created by constraint suppliers_pkey in ECOMM\TABLE\SUPPLIERS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX suppliers_pkey ON ecomm.suppliers USING btree (supplier_id);
