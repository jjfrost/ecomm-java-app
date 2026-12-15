CREATE UNIQUE INDEX customer_addresses_default_uq ON ecomm.customer_addresses USING btree (customer_id) WHERE (is_default = 'Y'::bpchar);
