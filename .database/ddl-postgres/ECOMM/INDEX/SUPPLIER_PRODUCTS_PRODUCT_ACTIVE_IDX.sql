CREATE INDEX supplier_products_product_active_idx ON ecomm.supplier_products USING btree (product_id, active_flag);
