CREATE TABLE ECOMM.product_attribute_values (
    value_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    attribute_id NUMBER(19) NOT NULL,
    attribute_value VARCHAR2(1000 CHAR) NOT NULL,
    CONSTRAINT product_attribute_values_pkey PRIMARY KEY (value_id),
    CONSTRAINT product_attribute_values_product_attribute_key
        UNIQUE (product_id, attribute_id),
    CONSTRAINT product_attribute_values_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT product_attribute_values_attribute_fk
        FOREIGN KEY (attribute_id)
        REFERENCES ECOMM.product_attributes(attribute_id)
) TABLESPACE USERS;
