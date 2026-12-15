ALTER TABLE "ecomm"."product_bundle_items"
    ADD CONSTRAINT "product_bundle_items_bundle_fk" FOREIGN KEY (bundle_id) REFERENCES ecomm.product_bundles(bundle_id);
