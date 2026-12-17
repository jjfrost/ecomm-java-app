CREATE TABLE ECOMM.shipments (
    shipment_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    warehouse_id NUMBER(19) NOT NULL,
    carrier_code VARCHAR2(40 CHAR) NOT NULL,
    service_level VARCHAR2(50 CHAR) NOT NULL,
    tracking_number VARCHAR2(100 CHAR),
    shipment_status VARCHAR2(30 CHAR) NOT NULL,
    shipped_at TIMESTAMP(6) WITH TIME ZONE,
    estimated_delivery_at TIMESTAMP(6) WITH TIME ZONE,
    delivered_at TIMESTAMP(6) WITH TIME ZONE,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT shipments_pkey PRIMARY KEY (shipment_id),
    CONSTRAINT shipments_tracking_number_key UNIQUE (tracking_number),
    CONSTRAINT shipments_order_fk
        FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT shipments_warehouse_fk
        FOREIGN KEY (warehouse_id)
        REFERENCES ECOMM.warehouses(warehouse_id),
    CONSTRAINT shipments_status_check CHECK (
        shipment_status IN (
            'PENDING',
            'READY',
            'SHIPPED',
            'IN_TRANSIT',
            'DELIVERED',
            'EXCEPTION',
            'CANCELLED'
        )
    )
) TABLESPACE USERS;
