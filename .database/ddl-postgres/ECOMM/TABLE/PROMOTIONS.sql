CREATE TABLE "ecomm"."promotions" (
    "promotion_id" bigint NOT NULL,
    "name" character varying(100) NOT NULL,
    "description" character varying(500),
    "discount_type" character varying(30) NOT NULL,
    "discount_value" numeric(12,2) NOT NULL,
    "valid_from" timestamp with time zone NOT NULL,
    "valid_to" timestamp with time zone NOT NULL,
    "is_active" character(1) NOT NULL,
    "priority" integer NOT NULL,
    "usage_limit" bigint,
    "usage_count" bigint NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_active_check" CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_discount_type_check" CHECK (((discount_type)::text = ANY ((ARRAY['PERCENTAGE'::character varying, 'FIXED_AMOUNT'::character varying])::text[])));

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_discount_value_check" CHECK (((discount_value >= (0)::numeric) AND (((discount_type)::text <> 'PERCENTAGE'::text) OR (discount_value <= (100)::numeric))));

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_usage_check" CHECK (((usage_count >= 0) AND ((usage_limit IS NULL) OR (usage_limit >= usage_count))));

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_window_check" CHECK ((valid_to > valid_from));

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_pkey" PRIMARY KEY (promotion_id);

ALTER TABLE "ecomm"."promotions"
    ADD CONSTRAINT "promotions_name_key" UNIQUE (name);
