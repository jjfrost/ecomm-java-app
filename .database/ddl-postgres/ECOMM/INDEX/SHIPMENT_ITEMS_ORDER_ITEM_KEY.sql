-- Extract artifact: created by constraint shipment_items_order_item_key in ECOMM\TABLE\SHIPMENT_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX shipment_items_order_item_key ON ecomm.shipment_items USING btree (order_item_id);
