CREATE TABLE ECOMM.warehouses (
    warehouse_id NUMBER(19) NOT NULL,
    warehouse_code VARCHAR2(30 CHAR) NOT NULL,
    warehouse_name VARCHAR2(100 CHAR) NOT NULL,
    location VARCHAR2(255 CHAR) NOT NULL,
    capacity NUMBER(10) NOT NULL,
    status VARCHAR2(20 CHAR) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT warehouses_pkey PRIMARY KEY (warehouse_id),
    CONSTRAINT warehouses_code_key UNIQUE (warehouse_code),
    CONSTRAINT warehouses_capacity_check CHECK (capacity >= 0),
    CONSTRAINT warehouses_status_check CHECK (
        status IN ('ACTIVE', 'INACTIVE', 'MAINTENANCE')
    )
) TABLESPACE USERS;
