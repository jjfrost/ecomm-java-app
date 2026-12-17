CREATE INDEX shipments_order_status_idx
    ON ECOMM.shipments (order_id, shipment_status) TABLESPACE USERS;
