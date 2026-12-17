CREATE INDEX shipment_items_shipment_order_idx
    ON ECOMM.shipment_items (shipment_id, shipment_item_id) TABLESPACE USERS;
