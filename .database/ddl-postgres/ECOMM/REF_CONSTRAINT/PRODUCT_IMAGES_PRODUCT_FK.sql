ALTER TABLE "ecomm"."product_images"
    ADD CONSTRAINT "product_images_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
