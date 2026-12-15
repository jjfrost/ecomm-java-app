-- Extract artifact: created by constraint product_attribute_values_product_attribute_key in ECOMM\TABLE\PRODUCT_ATTRIBUTE_VALUES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_attribute_values_product_attribute_key ON ecomm.product_attribute_values USING btree (product_id, attribute_id);
