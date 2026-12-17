CREATE TABLE ECOMM.stock_movements (
    movement_id NUMBER(19) NOT NULL,
    inventory_id NUMBER(19) NOT NULL,
    movement_type VARCHAR2(30 CHAR) NOT NULL,
    quantity NUMBER NOT NULL,
    reference_type VARCHAR2(30 CHAR),
    reference_id NUMBER(19),
    reason VARCHAR2(500 CHAR),
    performed_by VARCHAR2(100 CHAR) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT stock_movements_pkey PRIMARY KEY (movement_id),
    CONSTRAINT stock_movements_inventory_fk
        FOREIGN KEY (inventory_id)
        REFERENCES ECOMM.inventory(inventory_id),
    CONSTRAINT stock_movements_type_check CHECK (
        movement_type IN (
            'RECEIPT',
            'ADJUSTMENT_INCREASE',
            'ADJUSTMENT_DECREASE',
            'RESERVATION',
            'RELEASE',
            'SALE',
            'RETURN',
            'TRANSFER'
        )
    ),
    CONSTRAINT stock_movements_quantity_check CHECK (quantity > 0)
) TABLESPACE USERS;
