ALTER TABLE "ecomm"."payments"
    ADD CONSTRAINT "fk_payments_order" FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);
