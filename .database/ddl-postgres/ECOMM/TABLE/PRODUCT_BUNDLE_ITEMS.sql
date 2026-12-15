CREATE TABLE "ecomm"."product_bundle_items" (
    "bundle_item_id" bigint NOT NULL,
    "bundle_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "quantity" integer NOT NULL
) USING heap;

ALTER TABLE "ecomm"."product_bundle_items"
    ADD CONSTRAINT "product_bundle_items_quantity_check" CHECK (((quantity >= 1) AND (quantity <= 99)));

ALTER TABLE "ecomm"."product_bundle_items"
    ADD CONSTRAINT "product_bundle_items_pkey" PRIMARY KEY (bundle_item_id);

ALTER TABLE "ecomm"."product_bundle_items"
    ADD CONSTRAINT "product_bundle_items_bundle_product_key" UNIQUE (bundle_id, product_id);
