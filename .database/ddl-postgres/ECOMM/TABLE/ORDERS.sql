CREATE TABLE "ecomm"."orders" (
    "order_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "order_date" timestamp without time zone NOT NULL,
    "status" character varying(20) NOT NULL,
    "total_amount" numeric(12,2) NOT NULL,
    "created_at" timestamp without time zone,
    "updated_at" timestamp without time zone
) USING heap;

ALTER TABLE "ecomm"."orders"
    ADD CONSTRAINT "orders_pkey" PRIMARY KEY (order_id);
