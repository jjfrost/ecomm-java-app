-- Extract artifact: created by constraint price_list_items_pkey in ECOMM\TABLE\PRICE_LIST_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX price_list_items_pkey ON ecomm.price_list_items USING btree (price_list_item_id);
