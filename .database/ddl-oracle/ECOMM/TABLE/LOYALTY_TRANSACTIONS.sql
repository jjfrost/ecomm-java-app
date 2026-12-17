CREATE TABLE ECOMM.loyalty_transactions (
    loyalty_transaction_id NUMBER(19) NOT NULL,
    loyalty_account_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    transaction_type VARCHAR2(20 CHAR) NOT NULL,
    points_delta NUMBER(19) NOT NULL,
    balance_after NUMBER(19) NOT NULL,
    external_reference VARCHAR2(100 CHAR) NOT NULL,
    description VARCHAR2(500 CHAR),
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT loyalty_transactions_pkey PRIMARY KEY (loyalty_transaction_id),
    CONSTRAINT loyalty_transactions_customer_reference_key
        UNIQUE (customer_id, external_reference),
    CONSTRAINT loyalty_transactions_account_fk
        FOREIGN KEY (loyalty_account_id)
        REFERENCES ECOMM.loyalty_accounts(loyalty_account_id),
    CONSTRAINT loyalty_transactions_customer_fk
        FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT loyalty_transactions_type_check CHECK (
        transaction_type IN ('CREDIT', 'REDEMPTION')
    ),
    CONSTRAINT loyalty_transactions_balance_check CHECK (balance_after >= 0)
) TABLESPACE USERS;
