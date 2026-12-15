ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
