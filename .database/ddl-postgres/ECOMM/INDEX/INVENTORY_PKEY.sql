-- Extract artifact: created by constraint inventory_pkey in ECOMM\TABLE\INVENTORY.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX inventory_pkey ON ecomm.inventory USING btree (inventory_id);
