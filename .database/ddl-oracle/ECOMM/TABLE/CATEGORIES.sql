CREATE TABLE ECOMM.categories (
    category_id NUMBER(19) NOT NULL,
    category_name VARCHAR2(150 CHAR) NOT NULL,
    CONSTRAINT categories_pkey PRIMARY KEY (category_id)
) TABLESPACE USERS;
