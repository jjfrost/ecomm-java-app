ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_supplier_product_fk" FOREIGN KEY (supplier_product_id) REFERENCES ecomm.supplier_products(supplier_product_id);
