CREATE TABLE ECOMM.shipment_items (
    shipment_item_id NUMBER(19) NOT NULL,
    shipment_id NUMBER(19) NOT NULL,
    order_item_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    quantity NUMBER(10) NOT NULL,
    CONSTRAINT shipment_items_pkey PRIMARY KEY (shipment_item_id),
    CONSTRAINT shipment_items_order_item_key UNIQUE (order_item_id),
    CONSTRAINT shipment_items_shipment_fk
        FOREIGN KEY (shipment_id)
        REFERENCES ECOMM.shipments(shipment_id),
    CONSTRAINT shipment_items_order_item_fk
        FOREIGN KEY (order_item_id)
        REFERENCES ECOMM.order_items(order_item_id),
    CONSTRAINT shipment_items_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT shipment_items_quantity_check CHECK (quantity > 0)
) TABLESPACE USERS;
