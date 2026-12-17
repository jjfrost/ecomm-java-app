CREATE TABLE ECOMM.return_items (
    return_item_id NUMBER(19) NOT NULL,
    return_request_id NUMBER(19) NOT NULL,
    order_item_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    quantity NUMBER(10) NOT NULL,
    item_condition VARCHAR2(200 CHAR),
    disposition VARCHAR2(30 CHAR) NOT NULL,
    refund_amount NUMBER(19,2),
    CONSTRAINT return_items_pkey PRIMARY KEY (return_item_id),
    CONSTRAINT return_items_request_order_item_key
        UNIQUE (return_request_id, order_item_id),
    CONSTRAINT return_items_request_fk
        FOREIGN KEY (return_request_id)
        REFERENCES ECOMM.return_requests(return_request_id),
    CONSTRAINT return_items_order_item_fk
        FOREIGN KEY (order_item_id)
        REFERENCES ECOMM.order_items(order_item_id),
    CONSTRAINT return_items_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT return_items_quantity_check CHECK (quantity > 0),
    CONSTRAINT return_items_disposition_check CHECK (
        disposition IN (
            'PENDING',
            'RESTOCK',
            'REFURBISH',
            'RETURN_TO_VENDOR',
            'SCRAP',
            'REJECTED'
        )
    ),
    CONSTRAINT return_items_refund_check CHECK (
        refund_amount IS NULL OR refund_amount >= 0
    )
) TABLESPACE USERS;
