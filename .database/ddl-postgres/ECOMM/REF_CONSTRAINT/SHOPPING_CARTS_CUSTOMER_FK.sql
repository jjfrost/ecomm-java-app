ALTER TABLE "ecomm"."shopping_carts"
    ADD CONSTRAINT "shopping_carts_customer_fk" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
