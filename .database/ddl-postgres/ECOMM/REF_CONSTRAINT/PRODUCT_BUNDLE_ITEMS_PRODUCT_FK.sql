ALTER TABLE "ecomm"."product_bundle_items"
    ADD CONSTRAINT "product_bundle_items_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
