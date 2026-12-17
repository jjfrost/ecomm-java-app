CREATE TABLE ECOMM.products (
    product_id NUMBER(19) NOT NULL,
    sku VARCHAR2(64 CHAR) NOT NULL,
    name VARCHAR2(200 CHAR) NOT NULL,
    description VARCHAR2(2000 CHAR),
    price NUMBER(19,2) NOT NULL,
    is_active CHAR(1) DEFAULT 'N' NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    category_id NUMBER(19) NOT NULL,
    CONSTRAINT products_pkey PRIMARY KEY (product_id),
    CONSTRAINT products_category_fk FOREIGN KEY (category_id)
        REFERENCES ECOMM.categories(category_id),
    CONSTRAINT products_price_check CHECK (price >= 0),
    CONSTRAINT products_active_check CHECK (is_active IN ('Y', 'N'))
) TABLESPACE USERS;
