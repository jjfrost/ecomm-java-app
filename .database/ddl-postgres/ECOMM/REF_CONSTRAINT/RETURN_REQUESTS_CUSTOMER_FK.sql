ALTER TABLE "ecomm"."return_requests"
    ADD CONSTRAINT "return_requests_customer_fk" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
