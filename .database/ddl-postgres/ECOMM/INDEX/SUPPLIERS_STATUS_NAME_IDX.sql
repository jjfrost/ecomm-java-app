CREATE INDEX suppliers_status_name_idx ON ecomm.suppliers USING btree (supplier_status, upper((supplier_name)::text));
