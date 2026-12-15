CREATE TABLE "ecomm"."price_list_items" (
    "price_list_item_id" bigint NOT NULL,
    "price_list_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "price" numeric(12,2) NOT NULL,
    "minimum_quantity" numeric(10,2) NOT NULL,
    "valid_from" timestamp with time zone NOT NULL,
    "valid_to" timestamp with time zone,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_price_check" CHECK ((price >= (0)::numeric));

ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_quantity_check" CHECK ((minimum_quantity > (0)::numeric));

ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_window_check" CHECK (((valid_to IS NULL) OR (valid_to > valid_from)));

ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_pkey" PRIMARY KEY (price_list_item_id);

ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_list_product_key" UNIQUE (price_list_id, product_id);
