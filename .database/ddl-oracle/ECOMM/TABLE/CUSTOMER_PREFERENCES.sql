CREATE TABLE ECOMM.customer_preferences (
    preference_id NUMBER(19) NOT NULL,
    customer_id NUMBER(19) NOT NULL,
    preference_key VARCHAR2(80 CHAR) NOT NULL,
    preference_value VARCHAR2(500 CHAR) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT customer_preferences_pkey PRIMARY KEY (preference_id),
    CONSTRAINT customer_preferences_customer_key
        UNIQUE (customer_id, preference_key),
    CONSTRAINT customer_preferences_customer_fk
        FOREIGN KEY (customer_id)
        REFERENCES ECOMM.customers(customer_id)
) TABLESPACE USERS;
