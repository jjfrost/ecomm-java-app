CREATE TABLE ECOMM.customers (
    customer_id NUMBER(19) NOT NULL,
    name VARCHAR2(200 CHAR) NOT NULL,
    email VARCHAR2(320 CHAR) NOT NULL,
    home_address_street VARCHAR2(250 CHAR),
    home_address_city VARCHAR2(120 CHAR),
    home_address_zip VARCHAR2(20 CHAR),
    created_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    is_active CHAR(1) DEFAULT 'Y' NOT NULL,
    CONSTRAINT customers_pkey PRIMARY KEY (customer_id),
    CONSTRAINT customers_active_check CHECK (is_active IN ('Y', 'N'))
) TABLESPACE USERS;
