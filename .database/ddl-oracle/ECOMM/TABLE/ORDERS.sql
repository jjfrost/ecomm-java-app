CREATE TABLE ECOMM.orders (
    order_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    order_date TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    status VARCHAR2(20 CHAR) DEFAULT 'PENDING' NOT NULL,
    total_amount NUMBER(12,2) DEFAULT 0 NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT orders_pkey PRIMARY KEY (order_id),
    CONSTRAINT orders_customer_fk FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT orders_status_check CHECK (
        status IN ('PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPED',
                   'DELIVERED', 'CANCELLED')
    ),
    CONSTRAINT orders_total_check CHECK (total_amount >= 0)
) TABLESPACE USERS;
