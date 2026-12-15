ALTER TABLE "ecomm"."shipments"
    ADD CONSTRAINT "shipments_warehouse_fk" FOREIGN KEY (warehouse_id) REFERENCES ecomm.warehouses(warehouse_id);
