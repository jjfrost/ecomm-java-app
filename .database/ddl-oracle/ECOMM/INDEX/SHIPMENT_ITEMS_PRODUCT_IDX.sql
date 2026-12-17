CREATE INDEX shipment_items_product_idx
    ON ECOMM.shipment_items (product_id) TABLESPACE USERS;
