CREATE UNIQUE INDEX warehouses_code_ci_uq ON ecomm.warehouses USING btree (upper((warehouse_code)::text));
