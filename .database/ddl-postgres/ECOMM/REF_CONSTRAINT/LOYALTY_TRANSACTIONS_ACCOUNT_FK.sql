ALTER TABLE "ecomm"."loyalty_transactions"
    ADD CONSTRAINT "loyalty_transactions_account_fk" FOREIGN KEY (loyalty_account_id) REFERENCES ecomm.loyalty_accounts(loyalty_account_id);
