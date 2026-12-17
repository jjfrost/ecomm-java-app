CREATE TABLE ECOMM.return_requests (
    return_request_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    return_reason VARCHAR2(40 CHAR) NOT NULL,
    return_status VARCHAR2(30 CHAR) NOT NULL,
    authorization_code VARCHAR2(100 CHAR),
    customer_notes VARCHAR2(2000 CHAR),
    requested_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    authorized_at TIMESTAMP(6) WITH TIME ZONE,
    received_at TIMESTAMP(6) WITH TIME ZONE,
    completed_at TIMESTAMP(6) WITH TIME ZONE,
    CONSTRAINT return_requests_pkey PRIMARY KEY (return_request_id),
    CONSTRAINT return_requests_authorization_key UNIQUE (authorization_code),
    CONSTRAINT return_requests_order_fk
        FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT return_requests_customer_fk
        FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT return_requests_reason_check CHECK (
        return_reason IN (
            'DAMAGED',
            'DEFECTIVE',
            'WRONG_ITEM',
            'NOT_AS_DESCRIBED',
            'NO_LONGER_NEEDED',
            'OTHER'
        )
    ),
    CONSTRAINT return_requests_status_check CHECK (
        return_status IN (
            'REQUESTED',
            'AUTHORIZED',
            'IN_TRANSIT',
            'RECEIVED',
            'INSPECTED',
            'COMPLETED',
            'REJECTED',
            'CANCELLED'
        )
    )
) TABLESPACE USERS;
