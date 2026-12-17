CREATE INDEX shipments_warehouse_status_idx
    ON ECOMM.shipments (warehouse_id, shipment_status) TABLESPACE USERS;
