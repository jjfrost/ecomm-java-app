CREATE INDEX price_lists_effective_idx ON ecomm.price_lists USING btree (is_active, priority DESC, valid_from, valid_to);
