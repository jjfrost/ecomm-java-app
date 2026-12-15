-- Extract artifact: created by constraint return_items_pkey in ECOMM\TABLE\RETURN_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX return_items_pkey ON ecomm.return_items USING btree (return_item_id);
