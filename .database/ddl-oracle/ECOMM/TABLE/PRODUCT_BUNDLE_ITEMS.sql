CREATE TABLE ECOMM.product_bundle_items (
    bundle_item_id NUMBER(19) NOT NULL,
    bundle_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    quantity NUMBER(10) NOT NULL,
    CONSTRAINT product_bundle_items_pkey PRIMARY KEY (bundle_item_id),
    CONSTRAINT product_bundle_items_bundle_product_key
        UNIQUE (bundle_id, product_id),
    CONSTRAINT product_bundle_items_bundle_fk
        FOREIGN KEY (bundle_id)
        REFERENCES ECOMM.product_bundles(bundle_id),
    CONSTRAINT product_bundle_items_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT product_bundle_items_quantity_check CHECK (
        quantity BETWEEN 1 AND 99
    )
) TABLESPACE USERS;
