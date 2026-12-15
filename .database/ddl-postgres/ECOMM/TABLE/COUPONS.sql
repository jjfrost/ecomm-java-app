CREATE TABLE "ecomm"."coupons" (
    "coupon_id" bigint NOT NULL,
    "code" character varying(50) NOT NULL,
    "promotion_id" bigint NOT NULL,
    "valid_from" timestamp with time zone NOT NULL,
    "valid_to" timestamp with time zone NOT NULL,
    "usage_limit" bigint,
    "usage_count" bigint NOT NULL,
    "per_customer_limit" integer,
    "is_active" character(1) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."coupons"
    ADD CONSTRAINT "coupons_active_check" CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."coupons"
    ADD CONSTRAINT "coupons_usage_check" CHECK (((usage_count >= 0) AND ((usage_limit IS NULL) OR (usage_limit >= usage_count)) AND ((per_customer_limit IS NULL) OR (per_customer_limit > 0))));

ALTER TABLE "ecomm"."coupons"
    ADD CONSTRAINT "coupons_window_check" CHECK ((valid_to > valid_from));

ALTER TABLE "ecomm"."coupons"
    ADD CONSTRAINT "coupons_pkey" PRIMARY KEY (coupon_id);

ALTER TABLE "ecomm"."coupons"
    ADD CONSTRAINT "coupons_code_key" UNIQUE (code);
