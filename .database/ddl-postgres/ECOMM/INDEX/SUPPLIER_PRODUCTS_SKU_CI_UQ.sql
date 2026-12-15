CREATE UNIQUE INDEX supplier_products_sku_ci_uq ON ecomm.supplier_products USING btree (supplier_id, upper((supplier_sku)::text));
