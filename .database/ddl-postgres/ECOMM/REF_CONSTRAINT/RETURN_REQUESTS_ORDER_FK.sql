ALTER TABLE "ecomm"."return_requests"
    ADD CONSTRAINT "return_requests_order_fk" FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);
