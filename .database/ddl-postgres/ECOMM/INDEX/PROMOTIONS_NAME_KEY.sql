-- Extract artifact: created by constraint promotions_name_key in ECOMM\TABLE\PROMOTIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX promotions_name_key ON ecomm.promotions USING btree (name);
