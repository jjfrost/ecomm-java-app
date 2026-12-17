CREATE TABLE ECOMM.order_items (
    order_item_id NUMBER(19) NOT NULL,
    order_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    quantity NUMBER(10,2) NOT NULL,
    unit_price NUMBER(10,2) NOT NULL,
    CONSTRAINT order_items_pkey PRIMARY KEY (order_item_id),
    CONSTRAINT order_items_order_fk FOREIGN KEY (order_id)
        REFERENCES ECOMM.orders(order_id),
    CONSTRAINT order_items_product_fk FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT order_items_quantity_check CHECK (quantity > 0),
    CONSTRAINT order_items_price_check CHECK (unit_price >= 0)
) TABLESPACE USERS;
