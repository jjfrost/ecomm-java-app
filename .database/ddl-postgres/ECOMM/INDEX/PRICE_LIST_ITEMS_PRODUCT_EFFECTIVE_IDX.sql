CREATE INDEX price_list_items_product_effective_idx ON ecomm.price_list_items USING btree (product_id, minimum_quantity DESC, valid_from, valid_to, price_list_id);
