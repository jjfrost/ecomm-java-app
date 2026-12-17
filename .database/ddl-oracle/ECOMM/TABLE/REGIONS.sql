CREATE TABLE ECOMM.regions (
    region_id NUMBER(19) NOT NULL,
    region_name VARCHAR2(100 CHAR) NOT NULL,
    CONSTRAINT regions_pkey PRIMARY KEY (region_id),
    CONSTRAINT regions_name_key UNIQUE (region_name)
) TABLESPACE USERS;
