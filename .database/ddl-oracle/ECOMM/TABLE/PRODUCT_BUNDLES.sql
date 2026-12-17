CREATE TABLE ECOMM.product_bundles (
    bundle_id NUMBER(19) NOT NULL,
    bundle_name VARCHAR2(200 CHAR) NOT NULL,
    description VARCHAR2(2000 CHAR),
    price NUMBER(19,2) NOT NULL,
    is_active CHAR(1) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT product_bundles_pkey PRIMARY KEY (bundle_id),
    CONSTRAINT product_bundles_price_check CHECK (price >= 0),
    CONSTRAINT product_bundles_active_check CHECK (is_active IN ('Y', 'N'))
) TABLESPACE USERS;
