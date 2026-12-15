ALTER TABLE "ecomm"."payments"
    ADD CONSTRAINT "fk_payments_customer" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
