CREATE UNIQUE INDEX promotions_name_ci_uq ON ecomm.promotions USING btree (upper((name)::text));
