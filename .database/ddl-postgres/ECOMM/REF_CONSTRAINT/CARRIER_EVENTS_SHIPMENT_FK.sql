ALTER TABLE "ecomm"."carrier_events"
    ADD CONSTRAINT "carrier_events_shipment_fk" FOREIGN KEY (shipment_id) REFERENCES ecomm.shipments(shipment_id);
