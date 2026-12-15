ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
