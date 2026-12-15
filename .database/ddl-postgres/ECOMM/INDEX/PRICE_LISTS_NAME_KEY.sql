-- Extract artifact: created by constraint price_lists_name_key in ECOMM\TABLE\PRICE_LISTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX price_lists_name_key ON ecomm.price_lists USING btree (name);
