CREATE TABLE "ecomm"."fraud_review_queue" (
    "fraud_review_id" bigint DEFAULT nextval('ecomm.fraud_review_seq'::regclass) NOT NULL,
    "payment_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "risk_score" numeric(5,2) NOT NULL,
    "risk_reason" text NOT NULL,
    "review_status" character varying(30) NOT NULL,
    "queued_at" timestamp with time zone NOT NULL,
    "reviewed_at" timestamp with time zone,
    "reviewed_by" character varying(200),
    "review_notes" character varying(2000)
) USING heap;

ALTER TABLE "ecomm"."fraud_review_queue"
    ADD CONSTRAINT "fraud_review_queue_pkey" PRIMARY KEY (fraud_review_id);
