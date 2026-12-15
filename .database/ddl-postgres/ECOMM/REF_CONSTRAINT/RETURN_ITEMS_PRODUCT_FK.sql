ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
