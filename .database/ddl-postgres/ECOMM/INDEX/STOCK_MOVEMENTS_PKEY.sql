-- Extract artifact: created by constraint stock_movements_pkey in ECOMM\TABLE\STOCK_MOVEMENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX stock_movements_pkey ON ecomm.stock_movements USING btree (movement_id);
