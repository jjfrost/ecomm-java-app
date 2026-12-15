CREATE TABLE "ecomm"."order_items" (
    "order_item_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "quantity" numeric(10,2) NOT NULL,
    "unit_price" numeric(10,2) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."order_items"
    ADD CONSTRAINT "order_items_pkey" PRIMARY KEY (order_item_id);
