CREATE TABLE "ecomm"."return_items" (
    "return_item_id" bigint NOT NULL,
    "return_request_id" bigint NOT NULL,
    "order_item_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "quantity" integer NOT NULL,
    "item_condition" character varying(200),
    "disposition" character varying(30) NOT NULL,
    "refund_amount" numeric(19,2)
) USING heap;

ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_disposition_check" CHECK (((disposition)::text = ANY ((ARRAY['PENDING'::character varying, 'RESTOCK'::character varying, 'REFURBISH'::character varying, 'RETURN_TO_VENDOR'::character varying, 'SCRAP'::character varying, 'REJECTED'::character varying])::text[])));

ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_quantity_check" CHECK ((quantity > 0));

ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_refund_check" CHECK (((refund_amount IS NULL) OR (refund_amount >= (0)::numeric)));

ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_pkey" PRIMARY KEY (return_item_id);

ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_request_order_item_key" UNIQUE (return_request_id, order_item_id);
