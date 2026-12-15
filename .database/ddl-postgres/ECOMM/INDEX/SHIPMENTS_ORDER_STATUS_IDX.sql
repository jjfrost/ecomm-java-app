CREATE INDEX shipments_order_status_idx ON ecomm.shipments USING btree (order_id, shipment_status);
