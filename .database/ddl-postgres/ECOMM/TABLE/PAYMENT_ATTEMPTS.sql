CREATE TABLE "ecomm"."payment_attempts" (
    "payment_attempt_id" bigint NOT NULL,
    "payment_id" bigint NOT NULL,
    "attempt_number" integer NOT NULL,
    "idempotency_key" character varying(100) NOT NULL,
    "attempt_status" character varying(30) NOT NULL,
    "processor_transaction_id" character varying(150),
    "failure_reason" character varying(500),
    "attempted_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."payment_attempts"
    ADD CONSTRAINT "payment_attempts_number_check" CHECK ((attempt_number > 0));

ALTER TABLE "ecomm"."payment_attempts"
    ADD CONSTRAINT "payment_attempts_status_check" CHECK (((attempt_status)::text = ANY ((ARRAY['STARTED'::character varying, 'SUCCEEDED'::character varying, 'FAILED'::character varying])::text[])));

ALTER TABLE "ecomm"."payment_attempts"
    ADD CONSTRAINT "payment_attempts_pkey" PRIMARY KEY (payment_attempt_id);

ALTER TABLE "ecomm"."payment_attempts"
    ADD CONSTRAINT "payment_attempts_idempotency_key" UNIQUE (idempotency_key);

ALTER TABLE "ecomm"."payment_attempts"
    ADD CONSTRAINT "payment_attempts_payment_attempt_key" UNIQUE (payment_id, attempt_number);
