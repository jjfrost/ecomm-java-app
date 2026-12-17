CREATE TABLE ECOMM.purchase_orders (
    purchase_order_id NUMBER(19) NOT NULL,
    po_number VARCHAR2(50 CHAR) NOT NULL,
    supplier_id NUMBER(19) NOT NULL,
    warehouse_id NUMBER(19) NOT NULL,
    purchase_order_status VARCHAR2(30 CHAR) NOT NULL,
    order_date date NOT NULL,
    expected_date date NOT NULL,
    subtotal NUMBER(19,2) NOT NULL,
    tax_amount NUMBER(19,2) NOT NULL,
    shipping_amount NUMBER(19,2) NOT NULL,
    total_amount NUMBER(19,2) NOT NULL,
    created_by VARCHAR2(200 CHAR) NOT NULL,
    approved_by VARCHAR2(200 CHAR),
    approved_at TIMESTAMP(6) WITH TIME ZONE,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT purchase_orders_pkey PRIMARY KEY (purchase_order_id),
    CONSTRAINT purchase_orders_number_key UNIQUE (po_number),
    CONSTRAINT purchase_orders_supplier_fk
        FOREIGN KEY (supplier_id)
        REFERENCES ECOMM.suppliers(supplier_id),
    CONSTRAINT purchase_orders_warehouse_fk
        FOREIGN KEY (warehouse_id)
        REFERENCES ECOMM.warehouses(warehouse_id),
    CONSTRAINT purchase_orders_status_check CHECK (
        purchase_order_status IN (
            'DRAFT',
            'SUBMITTED',
            'APPROVED',
            'PARTIALLY_RECEIVED',
            'RECEIVED',
            'CLOSED',
            'CANCELLED'
        )
    ),
    CONSTRAINT purchase_orders_date_check CHECK (expected_date >= order_date),
    CONSTRAINT purchase_orders_amount_check CHECK (
        subtotal >= 0
        AND tax_amount >= 0
        AND shipping_amount >= 0
        AND total_amount = subtotal + tax_amount + shipping_amount
    )
) TABLESPACE USERS;
