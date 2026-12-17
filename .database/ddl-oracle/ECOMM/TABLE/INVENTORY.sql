CREATE TABLE ECOMM.inventory (
    inventory_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    quantity_on_hand NUMBER DEFAULT 0 NOT NULL,
    quantity_reserved NUMBER DEFAULT 0 NOT NULL,
    reorder_level NUMBER DEFAULT 0 NOT NULL,
    maximum_stock NUMBER DEFAULT 1000 NOT NULL,
    location VARCHAR2(100 CHAR) NOT NULL,
    last_updated TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT inventory_pkey PRIMARY KEY (inventory_id),
    CONSTRAINT inventory_product_fk FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT inventory_quantity_check CHECK (
        quantity_on_hand >= 0
        AND quantity_reserved >= 0
        AND quantity_reserved <= quantity_on_hand
        AND reorder_level >= 0
        AND maximum_stock >= quantity_on_hand
    )
) TABLESPACE USERS;
