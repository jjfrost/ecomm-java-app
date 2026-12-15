-- Extract artifact: created by constraint coupons_code_key in ECOMM\TABLE\COUPONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX coupons_code_key ON ecomm.coupons USING btree (code);
