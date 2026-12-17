CREATE TABLE ECOMM.supplier_products (
    supplier_product_id NUMBER(19) NOT NULL,
    supplier_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    supplier_sku VARCHAR2(100 CHAR) NOT NULL,
    unit_cost NUMBER(19,2) NOT NULL,
    minimum_order_quantity NUMBER(10) NOT NULL,
    lead_time_days NUMBER(10) NOT NULL,
    active_flag CHAR(1) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT supplier_products_pkey PRIMARY KEY (supplier_product_id),
    CONSTRAINT supplier_products_supplier_product_key
        UNIQUE (supplier_id, product_id),
    CONSTRAINT supplier_products_supplier_sku_key
        UNIQUE (supplier_id, supplier_sku),
    CONSTRAINT supplier_products_supplier_fk
        FOREIGN KEY (supplier_id)
        REFERENCES ECOMM.suppliers(supplier_id),
    CONSTRAINT supplier_products_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT supplier_products_cost_check CHECK (unit_cost > 0),
    CONSTRAINT supplier_products_quantity_check CHECK (
        minimum_order_quantity > 0
    ),
    CONSTRAINT supplier_products_lead_time_check CHECK (lead_time_days >= 0),
    CONSTRAINT supplier_products_active_check CHECK (active_flag IN ('Y', 'N'))
) TABLESPACE USERS;
