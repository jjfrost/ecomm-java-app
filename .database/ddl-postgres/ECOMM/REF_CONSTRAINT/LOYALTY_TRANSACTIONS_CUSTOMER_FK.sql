ALTER TABLE "ecomm"."loyalty_transactions"
    ADD CONSTRAINT "loyalty_transactions_customer_fk" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
