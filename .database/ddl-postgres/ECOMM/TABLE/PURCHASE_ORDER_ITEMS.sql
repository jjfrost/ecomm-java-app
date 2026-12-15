CREATE TABLE "ecomm"."purchase_order_items" (
    "purchase_order_item_id" bigint NOT NULL,
    "purchase_order_id" bigint NOT NULL,
    "supplier_product_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "ordered_quantity" integer NOT NULL,
    "received_quantity" integer NOT NULL,
    "unit_cost" numeric(19,2) NOT NULL,
    "line_total" numeric(19,2) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_amount_check" CHECK (((unit_cost > (0)::numeric) AND (line_total = (unit_cost * (ordered_quantity)::numeric))));

ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_quantity_check" CHECK (((ordered_quantity > 0) AND (received_quantity >= 0) AND (received_quantity <= ordered_quantity)));

ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_pkey" PRIMARY KEY (purchase_order_item_id);

ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_order_product_key" UNIQUE (purchase_order_id, supplier_product_id);
