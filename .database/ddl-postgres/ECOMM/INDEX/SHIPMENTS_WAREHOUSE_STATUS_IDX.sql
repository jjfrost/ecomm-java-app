CREATE INDEX shipments_warehouse_status_idx ON ecomm.shipments USING btree (warehouse_id, shipment_status);
