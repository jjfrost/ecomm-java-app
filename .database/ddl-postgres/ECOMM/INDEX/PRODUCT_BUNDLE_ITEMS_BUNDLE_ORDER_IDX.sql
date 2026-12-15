CREATE INDEX product_bundle_items_bundle_order_idx ON ecomm.product_bundle_items USING btree (bundle_id, bundle_item_id);
