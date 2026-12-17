CREATE TABLE ECOMM.shopping_carts (
    cart_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    status VARCHAR2(20 CHAR) NOT NULL,
    coupon_code VARCHAR2(50 CHAR),
    expires_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT shopping_carts_pkey PRIMARY KEY (cart_id),
    CONSTRAINT shopping_carts_customer_fk
        FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT shopping_carts_status_check CHECK (
        status IN ('ACTIVE', 'CHECKED_OUT', 'ABANDONED', 'EXPIRED')
    )
) TABLESPACE USERS;
