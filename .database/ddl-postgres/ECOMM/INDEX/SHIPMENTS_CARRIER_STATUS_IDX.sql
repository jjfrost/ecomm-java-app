CREATE INDEX shipments_carrier_status_idx ON ecomm.shipments USING btree (upper((carrier_code)::text), shipment_status);
