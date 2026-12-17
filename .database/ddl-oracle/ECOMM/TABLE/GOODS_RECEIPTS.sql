CREATE TABLE ECOMM.goods_receipts (
    goods_receipt_id NUMBER(19) NOT NULL,
    purchase_order_id NUMBER(19) NOT NULL,
    purchase_order_item_id NUMBER(19) NOT NULL,
    product_id NUMBER(19) NOT NULL,
    received_quantity NUMBER(10) NOT NULL,
    rejected_quantity NUMBER(10) NOT NULL,
    receipt_reference VARCHAR2(100 CHAR) NOT NULL,
    received_by VARCHAR2(200 CHAR) NOT NULL,
    received_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    notes VARCHAR2(1000 CHAR),
    CONSTRAINT goods_receipts_pkey PRIMARY KEY (goods_receipt_id),
    CONSTRAINT goods_receipts_reference_key UNIQUE (receipt_reference),
    CONSTRAINT goods_receipts_order_fk
        FOREIGN KEY (purchase_order_id)
        REFERENCES ECOMM.purchase_orders(purchase_order_id),
    CONSTRAINT goods_receipts_order_item_fk
        FOREIGN KEY (purchase_order_item_id)
        REFERENCES ECOMM.purchase_order_items(purchase_order_item_id),
    CONSTRAINT goods_receipts_product_fk
        FOREIGN KEY (product_id)
        REFERENCES ECOMM.products(product_id),
    CONSTRAINT goods_receipts_quantity_check CHECK (
        received_quantity > 0 AND rejected_quantity >= 0
    )
) TABLESPACE USERS;
