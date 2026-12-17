CREATE INDEX loyalty_transactions_customer_created_idx
    ON ECOMM.loyalty_transactions (
        customer_id,
        created_at DESC,
        loyalty_transaction_id DESC
    ) TABLESPACE USERS;
