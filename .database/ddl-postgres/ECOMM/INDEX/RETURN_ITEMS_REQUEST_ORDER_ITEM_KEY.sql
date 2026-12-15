-- Extract artifact: created by constraint return_items_request_order_item_key in ECOMM\TABLE\RETURN_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX return_items_request_order_item_key ON ecomm.return_items USING btree (return_request_id, order_item_id);
