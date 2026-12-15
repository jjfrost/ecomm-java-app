-- Extract artifact: created by constraint inventory_reservations_pkey in ECOMM\TABLE\INVENTORY_RESERVATIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX inventory_reservations_pkey ON ecomm.inventory_reservations USING btree (reservation_id);
