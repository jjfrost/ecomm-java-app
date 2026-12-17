CREATE TABLE ECOMM.countries (
    country_id VARCHAR2(2 CHAR) NOT NULL,
    country_name VARCHAR2(100 CHAR) NOT NULL,
    region_id NUMBER(19) NOT NULL,
    CONSTRAINT countries_pkey PRIMARY KEY (country_id),
    CONSTRAINT countries_region_fk
        FOREIGN KEY (region_id)
        REFERENCES ECOMM.regions(region_id)
) TABLESPACE USERS;
