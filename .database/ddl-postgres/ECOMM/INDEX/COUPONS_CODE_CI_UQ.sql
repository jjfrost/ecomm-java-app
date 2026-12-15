CREATE UNIQUE INDEX coupons_code_ci_uq ON ecomm.coupons USING btree (upper((code)::text));
