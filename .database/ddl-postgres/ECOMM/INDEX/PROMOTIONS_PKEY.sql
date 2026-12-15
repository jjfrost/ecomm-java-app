-- Extract artifact: created by constraint promotions_pkey in ECOMM\TABLE\PROMOTIONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX promotions_pkey ON ecomm.promotions USING btree (promotion_id);
