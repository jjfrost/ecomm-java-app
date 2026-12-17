CREATE TABLE ECOMM.product_images (
    image_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    image_url VARCHAR2(1000 CHAR) NOT NULL,
    alt_text VARCHAR2(250 CHAR) NOT NULL,
    sort_order NUMBER(10) NOT NULL,
    is_primary CHAR(1) NOT NULL,
    CONSTRAINT product_images_pkey PRIMARY KEY (image_id),
    CONSTRAINT product_images_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT product_images_sort_order_check CHECK (sort_order >= 0),
    CONSTRAINT product_images_primary_check CHECK (is_primary IN ('Y', 'N'))
) TABLESPACE USERS;
