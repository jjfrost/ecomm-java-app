CREATE INDEX loyalty_transactions_account_idx
    ON ECOMM.loyalty_transactions (loyalty_account_id) TABLESPACE USERS;
