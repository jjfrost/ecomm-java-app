CREATE INDEX purchase_order_items_supplier_product_idx
    ON ECOMM.purchase_order_items (supplier_product_id) TABLESPACE USERS;
