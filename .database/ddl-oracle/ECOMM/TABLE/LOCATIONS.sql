CREATE TABLE ECOMM.locations (
    location_id NUMBER(19) NOT NULL,
    street_address VARCHAR2(200 CHAR),
    postal_code VARCHAR2(20 CHAR),
    city VARCHAR2(100 CHAR) NOT NULL,
    state_province VARCHAR2(100 CHAR),
    country_id VARCHAR2(2 CHAR) NOT NULL,
    CONSTRAINT locations_pkey PRIMARY KEY (location_id),
    CONSTRAINT locations_country_fk
        FOREIGN KEY (country_id)
        REFERENCES ECOMM.countries(country_id)
) TABLESPACE USERS;
