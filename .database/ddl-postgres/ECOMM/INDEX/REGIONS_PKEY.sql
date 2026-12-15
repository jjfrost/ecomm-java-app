-- Extract artifact: created by constraint regions_pkey in ECOMM\TABLE\REGIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX regions_pkey ON ecomm.regions USING btree (region_id);
