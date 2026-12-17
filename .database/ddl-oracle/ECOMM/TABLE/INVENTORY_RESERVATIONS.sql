CREATE TABLE ECOMM.inventory_reservations (
    reservation_id NUMBER(19) NOT NULL,
    inventory_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    quantity NUMBER NOT NULL,
    status VARCHAR2(20 CHAR) NOT NULL,
    expires_at TIMESTAMP(6) WITH TIME ZONE,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    released_at TIMESTAMP(6) WITH TIME ZONE,
    CONSTRAINT inventory_reservations_pkey PRIMARY KEY (reservation_id),
    CONSTRAINT inventory_reservations_inventory_fk
        FOREIGN KEY (inventory_id)
        REFERENCES ECOMM.inventory(inventory_id),
    CONSTRAINT inventory_reservations_order_fk
        FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT inventory_reservations_quantity_check CHECK (quantity > 0),
    CONSTRAINT inventory_reservations_status_check CHECK (
        status IN ('ACTIVE', 'RELEASED', 'CONSUMED', 'EXPIRED')
    )
) TABLESPACE USERS;
