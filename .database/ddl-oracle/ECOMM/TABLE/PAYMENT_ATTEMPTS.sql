CREATE TABLE ECOMM.payment_attempts (
    payment_attempt_id NUMBER(19) NOT NULL,
    payment_id NUMBER(19) NOT NULL,
    attempt_number NUMBER(10) NOT NULL,
    idempotency_key VARCHAR2(100 CHAR) NOT NULL,
    attempt_status VARCHAR2(30 CHAR) NOT NULL,
    processor_transaction_id VARCHAR2(150 CHAR),
    failure_reason VARCHAR2(500 CHAR),
    attempted_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT payment_attempts_pkey PRIMARY KEY (payment_attempt_id),
    CONSTRAINT payment_attempts_idempotency_key UNIQUE (idempotency_key),
    CONSTRAINT payment_attempts_payment_attempt_key
        UNIQUE (payment_id, attempt_number),
    CONSTRAINT payment_attempts_payment_fk
        FOREIGN KEY (payment_id)
        REFERENCES ECOMM.payments(payment_id),
    CONSTRAINT payment_attempts_number_check CHECK (attempt_number > 0),
    CONSTRAINT payment_attempts_status_check CHECK (
        attempt_status IN ('STARTED', 'SUCCEEDED', 'FAILED')
    )
) TABLESPACE USERS;
