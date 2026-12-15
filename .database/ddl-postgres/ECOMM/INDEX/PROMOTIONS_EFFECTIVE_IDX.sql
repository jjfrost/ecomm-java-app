CREATE INDEX promotions_effective_idx ON ecomm.promotions USING btree (is_active, priority DESC, valid_from, valid_to);
