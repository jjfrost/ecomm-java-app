ALTER TABLE "ecomm"."order_items"
    ADD CONSTRAINT "fk_order_items_product" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
