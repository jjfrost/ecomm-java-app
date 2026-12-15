-- Extract artifact: created by constraint warehouses_code_key in ECOMM\TABLE\WAREHOUSES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX warehouses_code_key ON ecomm.warehouses USING btree (warehouse_code);
