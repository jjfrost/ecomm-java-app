CREATE TABLE ECOMM.loyalty_accounts (
    loyalty_account_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    points_balance NUMBER(19) NOT NULL,
    tier VARCHAR2(20 CHAR) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT loyalty_accounts_pkey PRIMARY KEY (loyalty_account_id),
    CONSTRAINT loyalty_accounts_customer_key UNIQUE (customer_id),
    CONSTRAINT loyalty_accounts_customer_fk
        FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT loyalty_accounts_balance_check CHECK (points_balance >= 0),
    CONSTRAINT loyalty_accounts_tier_check CHECK (
        tier IN ('BRONZE', 'SILVER', 'GOLD', 'PLATINUM')
    )
) TABLESPACE USERS;
