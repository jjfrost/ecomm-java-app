CREATE INDEX customer_addresses_customer_sort_idx ON ecomm.customer_addresses USING btree (customer_id, is_default DESC, created_at, address_id);
