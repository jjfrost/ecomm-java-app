ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
