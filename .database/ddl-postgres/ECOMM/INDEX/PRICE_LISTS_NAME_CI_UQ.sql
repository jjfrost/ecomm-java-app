CREATE UNIQUE INDEX price_lists_name_ci_uq ON ecomm.price_lists USING btree (upper((name)::text));
