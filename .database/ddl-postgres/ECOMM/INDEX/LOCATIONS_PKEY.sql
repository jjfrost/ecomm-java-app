-- Extract artifact: created by constraint locations_pkey in ECOMM\TABLE\LOCATIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX locations_pkey ON ecomm.locations USING btree (location_id);
