CREATE TABLE "ecomm"."loyalty_accounts" (
    "loyalty_account_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "points_balance" bigint NOT NULL,
    "tier" character varying(20) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."loyalty_accounts"
    ADD CONSTRAINT "loyalty_accounts_balance_check" CHECK ((points_balance >= 0));

ALTER TABLE "ecomm"."loyalty_accounts"
    ADD CONSTRAINT "loyalty_accounts_tier_check" CHECK (((tier)::text = ANY ((ARRAY['BRONZE'::character varying, 'SILVER'::character varying, 'GOLD'::character varying, 'PLATINUM'::character varying])::text[])));

ALTER TABLE "ecomm"."loyalty_accounts"
    ADD CONSTRAINT "loyalty_accounts_pkey" PRIMARY KEY (loyalty_account_id);

ALTER TABLE "ecomm"."loyalty_accounts"
    ADD CONSTRAINT "loyalty_accounts_customer_key" UNIQUE (customer_id);
