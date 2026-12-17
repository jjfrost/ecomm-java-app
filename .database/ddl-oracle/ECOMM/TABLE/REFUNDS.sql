CREATE TABLE ECOMM.refunds (
    refund_id NUMBER(19) NOT NULL,
    payment_id NUMBER(19) NOT NULL,
    amount NUMBER(19,2) NOT NULL,
    reason VARCHAR2(500 CHAR) NOT NULL,
    refund_status VARCHAR2(30 CHAR) NOT NULL,
    processor_refund_id VARCHAR2(150 CHAR),
    idempotency_key VARCHAR2(100 CHAR) NOT NULL,
    requested_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    processed_at TIMESTAMP(6) WITH TIME ZONE,
    CONSTRAINT refunds_pkey PRIMARY KEY (refund_id),
    CONSTRAINT refunds_idempotency_key UNIQUE (idempotency_key),
    CONSTRAINT refunds_payment_fk
        FOREIGN KEY (payment_id)
        REFERENCES ECOMM.payments(payment_id),
    CONSTRAINT refunds_amount_check CHECK (amount > 0),
    CONSTRAINT refunds_status_check CHECK (
        refund_status IN (
            'PENDING',
            'APPROVED',
            'PROCESSING',
            'COMPLETED',
            'REJECTED',
            'FAILED',
            'CANCELLED'
        )
    )
) TABLESPACE USERS;
