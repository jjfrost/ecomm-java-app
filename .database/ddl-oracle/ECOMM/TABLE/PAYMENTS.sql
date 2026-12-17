CREATE TABLE ECOMM.payments (
    payment_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    payment_method VARCHAR2(30 CHAR) NOT NULL,
    amount NUMBER(19,2) NOT NULL,
    paid_at TIMESTAMP(6) WITH TIME ZONE,
    confirmation VARCHAR2(100 CHAR),
    created_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    processor_transaction_id VARCHAR2(150 CHAR) NOT NULL,
    payment_status VARCHAR2(30 CHAR) DEFAULT 'PENDING' NOT NULL,
    failure_reason VARCHAR2(500 CHAR),
    CONSTRAINT payments_pkey PRIMARY KEY (payment_id),
    CONSTRAINT payments_processor_key UNIQUE (processor_transaction_id),
    CONSTRAINT payments_order_fk FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT payments_customer_fk FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT payments_amount_check CHECK (amount > 0),
    CONSTRAINT payments_method_check CHECK (
        payment_method IN ('CARD', 'DIGITAL_WALLET', 'BANK_TRANSFER',
                           'GIFT_CARD', 'CASH_ON_DELIVERY')
    ),
    CONSTRAINT payments_status_check CHECK (
        payment_status IN ('PENDING', 'AUTHORIZED', 'CAPTURED', 'SETTLED',
                           'FAILED', 'VOIDED', 'PARTIALLY_REFUNDED', 'REFUNDED')
    )
) TABLESPACE USERS;
