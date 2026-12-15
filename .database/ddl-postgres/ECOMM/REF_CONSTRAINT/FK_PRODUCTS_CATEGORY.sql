ALTER TABLE "ecomm"."products"
    ADD CONSTRAINT "fk_products_category" FOREIGN KEY (category_id) REFERENCES ecomm.categories(category_id);
