-- Extract artifact: created by constraint warehouses_pkey in ECOMM\TABLE\WAREHOUSES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX warehouses_pkey ON ecomm.warehouses USING btree (warehouse_id);
