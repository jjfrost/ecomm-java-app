CREATE TABLE ECOMM.purchase_order_items (
    purchase_order_item_id NUMBER(19) NOT NULL,
    purchase_order_id NUMBER(19) NOT NULL,
    supplier_product_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    ordered_quantity NUMBER(10) NOT NULL,
    received_quantity NUMBER(10) NOT NULL,
    unit_cost NUMBER(19,2) NOT NULL,
    line_total NUMBER(19,2) NOT NULL,
    CONSTRAINT purchase_order_items_pkey PRIMARY KEY (purchase_order_item_id),
    CONSTRAINT purchase_order_items_order_product_key
        UNIQUE (purchase_order_id, supplier_product_id),
    CONSTRAINT purchase_order_items_order_fk
        FOREIGN KEY (purchase_order_id)
        REFERENCES ECOMM.purchase_orders(purchase_order_id),
    CONSTRAINT purchase_order_items_supplier_product_fk
        FOREIGN KEY (supplier_product_id)
        REFERENCES ECOMM.supplier_products(supplier_product_id),
    CONSTRAINT purchase_order_items_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT purchase_order_items_quantity_check CHECK (
        ordered_quantity > 0
        AND received_quantity >= 0
        AND received_quantity <= ordered_quantity
    ),
    CONSTRAINT purchase_order_items_amount_check CHECK (
        unit_cost > 0
        AND line_total = unit_cost * ordered_quantity
    )
) TABLESPACE USERS;
