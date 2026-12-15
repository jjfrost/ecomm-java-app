CREATE TABLE "ecomm"."shipment_items" (
    "shipment_item_id" bigint NOT NULL,
    "shipment_id" bigint NOT NULL,
    "order_item_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "quantity" integer NOT NULL
) USING heap;

ALTER TABLE "ecomm"."shipment_items"
    ADD CONSTRAINT "shipment_items_quantity_check" CHECK ((quantity > 0));

ALTER TABLE "ecomm"."shipment_items"
    ADD CONSTRAINT "shipment_items_pkey" PRIMARY KEY (shipment_item_id);

ALTER TABLE "ecomm"."shipment_items"
    ADD CONSTRAINT "shipment_items_order_item_key" UNIQUE (order_item_id);
