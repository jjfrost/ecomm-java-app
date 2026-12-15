-- Extract artifact: created by constraint coupons_pkey in ECOMM\TABLE\COUPONS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX coupons_pkey ON ecomm.coupons USING btree (coupon_id);
