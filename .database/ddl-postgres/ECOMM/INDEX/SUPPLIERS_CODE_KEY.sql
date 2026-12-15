-- Extract artifact: created by constraint suppliers_code_key in ECOMM\TABLE\SUPPLIERS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX suppliers_code_key ON ecomm.suppliers USING btree (supplier_code);
