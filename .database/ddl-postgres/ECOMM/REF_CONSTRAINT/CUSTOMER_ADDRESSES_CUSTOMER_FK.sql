ALTER TABLE "ecomm"."customer_addresses"
    ADD CONSTRAINT "customer_addresses_customer_fk" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
