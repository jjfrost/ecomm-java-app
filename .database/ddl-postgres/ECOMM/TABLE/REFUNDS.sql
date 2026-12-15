CREATE TABLE "ecomm"."refunds" (
    "refund_id" bigint NOT NULL,
    "payment_id" bigint NOT NULL,
    "amount" numeric(19,2) NOT NULL,
    "reason" character varying(500) NOT NULL,
    "refund_status" character varying(30) NOT NULL,
    "processor_refund_id" character varying(150),
    "idempotency_key" character varying(100) NOT NULL,
    "requested_at" timestamp with time zone NOT NULL,
    "processed_at" timestamp with time zone
) USING heap;

ALTER TABLE "ecomm"."refunds"
    ADD CONSTRAINT "refunds_amount_check" CHECK ((amount > (0)::numeric));

ALTER TABLE "ecomm"."refunds"
    ADD CONSTRAINT "refunds_status_check" CHECK (((refund_status)::text = ANY ((ARRAY['PENDING'::character varying, 'APPROVED'::character varying, 'PROCESSING'::character varying, 'COMPLETED'::character varying, 'REJECTED'::character varying, 'FAILED'::character varying, 'CANCELLED'::character varying])::text[])));

ALTER TABLE "ecomm"."refunds"
    ADD CONSTRAINT "refunds_pkey" PRIMARY KEY (refund_id);

ALTER TABLE "ecomm"."refunds"
    ADD CONSTRAINT "refunds_idempotency_key" UNIQUE (idempotency_key);
