-- Extract artifact: created by constraint product_attributes_pkey in ECOMM\TABLE\PRODUCT_ATTRIBUTES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX product_attributes_pkey ON ecomm.product_attributes USING btree (attribute_id);
