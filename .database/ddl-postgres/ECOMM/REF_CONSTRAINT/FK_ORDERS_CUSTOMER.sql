ALTER TABLE "ecomm"."orders"
    ADD CONSTRAINT "fk_orders_customer" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
