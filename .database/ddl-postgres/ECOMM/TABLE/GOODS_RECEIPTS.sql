CREATE TABLE "ecomm"."goods_receipts" (
    "goods_receipt_id" bigint NOT NULL,
    "purchase_order_id" bigint NOT NULL,
    "purchase_order_item_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "received_quantity" integer NOT NULL,
    "rejected_quantity" integer NOT NULL,
    "receipt_reference" character varying(100) NOT NULL,
    "received_by" character varying(200) NOT NULL,
    "received_at" timestamp with time zone NOT NULL,
    "notes" character varying(1000)
) USING heap;

ALTER TABLE "ecomm"."goods_receipts"
    ADD CONSTRAINT "goods_receipts_quantity_check" CHECK (((received_quantity > 0) AND (rejected_quantity >= 0)));

ALTER TABLE "ecomm"."goods_receipts"
    ADD CONSTRAINT "goods_receipts_pkey" PRIMARY KEY (goods_receipt_id);

ALTER TABLE "ecomm"."goods_receipts"
    ADD CONSTRAINT "goods_receipts_reference_key" UNIQUE (receipt_reference);
