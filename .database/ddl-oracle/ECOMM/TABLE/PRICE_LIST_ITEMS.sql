CREATE TABLE ECOMM.price_list_items (
    price_list_item_id NUMBER(19) NOT NULL,
    price_list_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    price NUMBER(12,2) NOT NULL,
    minimum_quantity NUMBER(10,2) NOT NULL,
    valid_from TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    valid_to TIMESTAMP(6) WITH TIME ZONE,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT price_list_items_pkey PRIMARY KEY (price_list_item_id),
    CONSTRAINT price_list_items_list_product_key
        UNIQUE (price_list_id, product_id),
    CONSTRAINT price_list_items_list_fk
        FOREIGN KEY (price_list_id)
        REFERENCES ECOMM.price_lists(price_list_id),
    CONSTRAINT price_list_items_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT price_list_items_price_check CHECK (price >= 0),
    CONSTRAINT price_list_items_quantity_check CHECK (minimum_quantity > 0),
    CONSTRAINT price_list_items_window_check CHECK (
        valid_to IS NULL OR valid_to > valid_from
    )
) TABLESPACE USERS;
