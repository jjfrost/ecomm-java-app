ALTER TABLE "ecomm"."inventory"
    ADD CONSTRAINT "fk_inventory_product" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
