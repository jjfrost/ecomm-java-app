CREATE TABLE ECOMM.product_attributes (
    attribute_id NUMBER(19) NOT NULL,
    attribute_name VARCHAR2(120 CHAR) NOT NULL,
    data_type VARCHAR2(20 CHAR) NOT NULL,
    is_required CHAR(1) NOT NULL,
    CONSTRAINT product_attributes_pkey PRIMARY KEY (attribute_id),
    CONSTRAINT product_attributes_data_type_check CHECK (
        data_type IN ('TEXT', 'NUMBER', 'BOOLEAN', 'DATE')
    ),
    CONSTRAINT product_attributes_required_check CHECK (
        is_required IN ('Y', 'N')
    )
) TABLESPACE USERS;
