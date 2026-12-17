CREATE INDEX shipments_carrier_status_idx
    ON ECOMM.shipments (upper(carrier_code), shipment_status) TABLESPACE USERS;
