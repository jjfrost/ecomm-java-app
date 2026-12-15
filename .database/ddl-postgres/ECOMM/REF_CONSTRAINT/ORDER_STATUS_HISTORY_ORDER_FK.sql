ALTER TABLE "ecomm"."order_status_history"
    ADD CONSTRAINT "order_status_history_order_fk" FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);
