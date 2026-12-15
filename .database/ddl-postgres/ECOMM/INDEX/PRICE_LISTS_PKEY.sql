-- Extract artifact: created by constraint price_lists_pkey in ECOMM\TABLE\PRICE_LISTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX price_lists_pkey ON ecomm.price_lists USING btree (price_list_id);
