CREATE TABLE ECOMM.carrier_events (
    carrier_event_id NUMBER(19) NOT NULL,
    shipment_id NUMBER(19) NOT NULL,
    event_code VARCHAR2(40 CHAR) NOT NULL,
    event_description VARCHAR2(500 CHAR) NOT NULL,
    event_location VARCHAR2(200 CHAR),
    event_time TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    received_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT carrier_events_pkey PRIMARY KEY (carrier_event_id),
    CONSTRAINT carrier_events_shipment_fk
        FOREIGN KEY (shipment_id)
        REFERENCES ECOMM.shipments(shipment_id),
    CONSTRAINT carrier_events_code_check CHECK (
        event_code IN (
            'LABEL_CREATED',
            'PICKED_UP',
            'IN_TRANSIT',
            'OUT_FOR_DELIVERY',
            'DELIVERED',
            'DELIVERY_EXCEPTION',
            'RETURNED_TO_SENDER'
        )
    )
) TABLESPACE USERS;
