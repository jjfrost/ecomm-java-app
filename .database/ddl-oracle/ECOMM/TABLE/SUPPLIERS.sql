CREATE TABLE ECOMM.suppliers (
    supplier_id NUMBER(19) NOT NULL,
    supplier_code VARCHAR2(40 CHAR) NOT NULL,
    supplier_name VARCHAR2(200 CHAR) NOT NULL,
    contact_name VARCHAR2(200 CHAR),
    contact_email VARCHAR2(320 CHAR) NOT NULL,
    contact_phone VARCHAR2(40 CHAR),
    supplier_status VARCHAR2(30 CHAR) NOT NULL,
    lead_time_days NUMBER(10) NOT NULL,
    payment_terms VARCHAR2(100 CHAR) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT suppliers_pkey PRIMARY KEY (supplier_id),
    CONSTRAINT suppliers_code_key UNIQUE (supplier_code),
    CONSTRAINT suppliers_status_check CHECK (
        supplier_status IN ('ACTIVE', 'ON_HOLD', 'INACTIVE')
    ),
    CONSTRAINT suppliers_lead_time_check CHECK (lead_time_days >= 0)
) TABLESPACE USERS;
