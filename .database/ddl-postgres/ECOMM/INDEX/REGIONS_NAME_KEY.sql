-- Extract artifact: created by constraint regions_name_key in ECOMM\TABLE\REGIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX regions_name_key ON ecomm.regions USING btree (region_name);
