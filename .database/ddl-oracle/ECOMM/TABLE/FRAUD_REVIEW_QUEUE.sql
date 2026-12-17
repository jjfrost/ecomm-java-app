CREATE TABLE ECOMM.fraud_review_queue (
    fraud_review_id NUMBER(19) NOT NULL,
    payment_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    risk_score NUMBER(5,2) NOT NULL,
    risk_reason VARCHAR2(1000 CHAR) NOT NULL,
    review_status VARCHAR2(30 CHAR) DEFAULT 'PENDING' NOT NULL,
    queued_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    reviewed_at TIMESTAMP(6) WITH TIME ZONE,
    reviewed_by VARCHAR2(200 CHAR),
    review_notes VARCHAR2(2000 CHAR),
    CONSTRAINT fraud_review_queue_pkey PRIMARY KEY (fraud_review_id),
    CONSTRAINT fraud_review_payment_fk FOREIGN KEY (payment_id)
        REFERENCES ECOMM.payments(payment_id),
    CONSTRAINT fraud_review_order_fk FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT fraud_review_customer_fk FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT fraud_review_score_check CHECK (risk_score BETWEEN 0 AND 100),
    CONSTRAINT fraud_review_status_check CHECK (
        review_status IN ('PENDING', 'IN_REVIEW', 'APPROVED',
                          'REJECTED', 'CANCELLED')
    )
) TABLESPACE USERS;
