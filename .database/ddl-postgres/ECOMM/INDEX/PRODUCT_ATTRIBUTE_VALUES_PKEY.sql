-- Extract artifact: created by constraint product_attribute_values_pkey in ECOMM\TABLE\PRODUCT_ATTRIBUTE_VALUES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_attribute_values_pkey ON ecomm.product_attribute_values USING btree (value_id);
