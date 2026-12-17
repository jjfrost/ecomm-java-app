CREATE TABLE ECOMM.customer_addresses (
    address_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    address_type VARCHAR2(20 CHAR) NOT NULL,
    label VARCHAR2(80 CHAR) NOT NULL,
    street VARCHAR2(250 CHAR) NOT NULL,
    city VARCHAR2(120 CHAR) NOT NULL,
    state VARCHAR2(120 CHAR),
    zip VARCHAR2(20 CHAR) NOT NULL,
    country_code VARCHAR2(2 CHAR) NOT NULL,
    is_default CHAR(1) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT customer_addresses_pkey PRIMARY KEY (address_id),
    CONSTRAINT customer_addresses_customer_fk
        FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id),
    CONSTRAINT customer_addresses_type_check CHECK (
        address_type IN ('HOME', 'BILLING', 'SHIPPING', 'OTHER')
    ),
    CONSTRAINT customer_addresses_default_check CHECK (
        is_default IN ('Y', 'N')
    ),
    CONSTRAINT customer_addresses_country_code_check CHECK (
        LENGTH(country_code) = 2
    )
) TABLESPACE USERS;
