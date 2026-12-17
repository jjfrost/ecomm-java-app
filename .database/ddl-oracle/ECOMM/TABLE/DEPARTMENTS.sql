CREATE TABLE ECOMM.departments (
    department_id NUMBER(19) NOT NULL,
    department_name VARCHAR2(100 CHAR) NOT NULL,
    manager_id NUMBER(19),
    location_id NUMBER(19),
    CONSTRAINT departments_pkey PRIMARY KEY (department_id),
    CONSTRAINT departments_name_key UNIQUE (department_name),
    CONSTRAINT departments_location_fk
        FOREIGN KEY (location_id)
        REFERENCES ECOMM.locations(location_id)
) TABLESPACE USERS;
