ALTER TABLE "ecomm"."customer_preferences"
    ADD CONSTRAINT "customer_preferences_customer_fk" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
