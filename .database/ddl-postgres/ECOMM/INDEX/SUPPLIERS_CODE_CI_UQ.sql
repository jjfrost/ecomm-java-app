CREATE UNIQUE INDEX suppliers_code_ci_uq ON ecomm.suppliers USING btree (upper((supplier_code)::text));
