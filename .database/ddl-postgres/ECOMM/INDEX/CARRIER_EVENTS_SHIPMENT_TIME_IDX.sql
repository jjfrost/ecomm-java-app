CREATE INDEX carrier_events_shipment_time_idx ON ecomm.carrier_events USING btree (shipment_id, event_time, carrier_event_id);
