CREATE TABLE ECOMM.cart_items (
    cart_item_id NUMBER(19) NOT NULL,
    cart_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    quantity NUMBER(10,2) NOT NULL,
    unit_price NUMBER(12,2) NOT NULL,
    unit_discount NUMBER(12,2) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT cart_items_pkey PRIMARY KEY (cart_item_id),
    CONSTRAINT cart_items_cart_product_key UNIQUE (cart_id, product_id),
    CONSTRAINT cart_items_cart_fk
        FOREIGN KEY (cart_id)
        REFERENCES ECOMM.shopping_carts(cart_id),
    CONSTRAINT cart_items_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT cart_items_quantity_check CHECK (quantity > 0),
    CONSTRAINT cart_items_price_check CHECK (unit_price >= 0),
    CONSTRAINT cart_items_discount_check CHECK (
        unit_discount >= 0 AND unit_discount <= unit_price
    )
) TABLESPACE USERS;
