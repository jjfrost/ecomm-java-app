-- Extract artifact: created by constraint shipment_items_pkey in ECOMM\TABLE\SHIPMENT_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX shipment_items_pkey ON ecomm.shipment_items USING btree (shipment_item_id);
