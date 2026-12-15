ALTER TABLE "ecomm"."inventory_reservations"
    ADD CONSTRAINT "inventory_reservations_order_fk" FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);
