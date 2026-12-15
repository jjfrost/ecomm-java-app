ALTER TABLE "ecomm"."shipments"
    ADD CONSTRAINT "shipments_order_fk" FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);
