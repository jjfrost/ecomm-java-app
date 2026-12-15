ALTER TABLE "ecomm"."shipment_items"
    ADD CONSTRAINT "shipment_items_shipment_fk" FOREIGN KEY (shipment_id) REFERENCES ecomm.shipments(shipment_id);
