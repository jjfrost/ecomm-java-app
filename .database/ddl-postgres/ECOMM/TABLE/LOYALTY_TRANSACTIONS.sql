CREATE TABLE "ecomm"."loyalty_transactions" (
    "loyalty_transaction_id" bigint NOT NULL,
    "loyalty_account_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "transaction_type" character varying(20) NOT NULL,
    "points_delta" bigint NOT NULL,
    "balance_after" bigint NOT NULL,
    "external_reference" character varying(100) NOT NULL,
    "description" character varying(500),
    "created_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."loyalty_transactions"
    ADD CONSTRAINT "loyalty_transactions_balance_check" CHECK ((balance_after >= 0));

ALTER TABLE "ecomm"."loyalty_transactions"
    ADD CONSTRAINT "loyalty_transactions_type_check" CHECK (((transaction_type)::text = ANY ((ARRAY['CREDIT'::character varying, 'REDEMPTION'::character varying])::text[])));

ALTER TABLE "ecomm"."loyalty_transactions"
    ADD CONSTRAINT "loyalty_transactions_pkey" PRIMARY KEY (loyalty_transaction_id);

ALTER TABLE "ecomm"."loyalty_transactions"
    ADD CONSTRAINT "loyalty_transactions_customer_reference_key" UNIQUE (customer_id, external_reference);
