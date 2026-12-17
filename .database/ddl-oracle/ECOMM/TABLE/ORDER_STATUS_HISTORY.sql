CREATE TABLE ECOMM.order_status_history (
    history_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    previous_status VARCHAR2(20 CHAR),
    new_status VARCHAR2(20 CHAR) NOT NULL,
    changed_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    changed_by VARCHAR2(100 CHAR) NOT NULL,
    notes VARCHAR2(500 CHAR),
    CONSTRAINT order_status_history_pkey PRIMARY KEY (history_id),
    CONSTRAINT order_status_history_order_fk
        FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT order_status_history_previous_check CHECK (
        previous_status IS NULL
        OR previous_status IN (
            'PENDING',
            'CONFIRMED',
            'PROCESSING',
            'SHIPPED',
            'DELIVERED',
            'CANCELLED'
        )
    ),
    CONSTRAINT order_status_history_new_check CHECK (
        new_status IN (
            'PENDING',
            'CONFIRMED',
            'PROCESSING',
            'SHIPPED',
            'DELIVERED',
            'CANCELLED'
        )
    )
) TABLESPACE USERS;
