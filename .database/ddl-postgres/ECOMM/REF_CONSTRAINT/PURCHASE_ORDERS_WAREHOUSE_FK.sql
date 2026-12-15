ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_warehouse_fk" FOREIGN KEY (warehouse_id) REFERENCES ecomm.warehouses(warehouse_id);
