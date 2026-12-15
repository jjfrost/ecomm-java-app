CREATE TABLE "ecomm"."cart_items" (
    "cart_item_id" bigint NOT NULL,
    "cart_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "quantity" numeric(10,2) NOT NULL,
    "unit_price" numeric(12,2) NOT NULL,
    "unit_discount" numeric(12,2) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_discount_check" CHECK (((unit_discount >= (0)::numeric) AND (unit_discount <= unit_price)));

ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_price_check" CHECK ((unit_price >= (0)::numeric));

ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_quantity_check" CHECK ((quantity > (0)::numeric));

ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_pkey" PRIMARY KEY (cart_item_id);

ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_cart_product_key" UNIQUE (cart_id, product_id);
