CREATE UNIQUE INDEX product_attributes_name_ci_uq ON ecomm.product_attributes USING btree (upper((attribute_name)::text));
