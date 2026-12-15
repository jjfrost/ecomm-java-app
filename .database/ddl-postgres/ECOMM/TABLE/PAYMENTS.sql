CREATE TABLE "ecomm"."payments" (
    "payment_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "payment_method" character varying(30) NOT NULL,
    "amount" numeric(12,2) NOT NULL,
    "paid_at" timestamp without time zone NOT NULL,
    "confirmation" character varying(100),
    "created_at" timestamp without time zone,
    "processor_transaction_id" character varying(100),
    "payment_status" character varying(20) DEFAULT 'PENDING'::character varying,
    "failure_reason" character varying(500)
) USING heap;

ALTER TABLE "ecomm"."payments"
    ADD CONSTRAINT "payments_pkey" PRIMARY KEY (payment_id);
