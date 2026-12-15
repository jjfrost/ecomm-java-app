-- Extract artifact: created by constraint purchase_order_items_pkey in ECOMM\TABLE\PURCHASE_ORDER_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX purchase_order_items_pkey ON ecomm.purchase_order_items USING btree (purchase_order_item_id);
