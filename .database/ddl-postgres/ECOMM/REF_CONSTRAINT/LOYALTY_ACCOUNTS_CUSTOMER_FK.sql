ALTER TABLE "ecomm"."loyalty_accounts"
    ADD CONSTRAINT "loyalty_accounts_customer_fk" FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);
