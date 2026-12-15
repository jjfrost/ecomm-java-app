ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
