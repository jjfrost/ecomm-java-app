ALTER TABLE "ecomm"."product_attribute_values"
    ADD CONSTRAINT "product_attribute_values_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
