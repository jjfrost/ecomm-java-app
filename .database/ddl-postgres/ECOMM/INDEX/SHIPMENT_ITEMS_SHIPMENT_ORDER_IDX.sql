CREATE INDEX shipment_items_shipment_order_idx ON ecomm.shipment_items USING btree (shipment_id, shipment_item_id);
