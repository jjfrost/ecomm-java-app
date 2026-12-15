-- Extract artifact: created by constraint countries_pkey in ECOMM\TABLE\COUNTRIES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX countries_pkey ON ecomm.countries USING btree (country_id);
