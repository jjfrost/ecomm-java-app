ALTER TABLE "ecomm"."shipment_items"
    ADD CONSTRAINT "shipment_items_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
