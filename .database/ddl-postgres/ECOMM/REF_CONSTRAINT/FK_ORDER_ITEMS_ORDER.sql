ALTER TABLE "ecomm"."order_items"
    ADD CONSTRAINT "fk_order_items_order" FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);
