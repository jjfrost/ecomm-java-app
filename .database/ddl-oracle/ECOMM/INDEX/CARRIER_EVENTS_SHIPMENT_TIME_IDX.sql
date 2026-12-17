CREATE INDEX carrier_events_shipment_time_idx
    ON ECOMM.carrier_events (shipment_id, event_time, carrier_event_id) TABLESPACE USERS;
