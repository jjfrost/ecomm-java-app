CREATE TABLE "ecomm"."price_lists" (
    "price_list_id" bigint NOT NULL,
    "name" character varying(100) NOT NULL,
    "currency_code" character varying(3) NOT NULL,
    "valid_from" timestamp with time zone NOT NULL,
    "valid_to" timestamp with time zone,
    "is_active" character(1) NOT NULL,
    "priority" integer NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."price_lists"
    ADD CONSTRAINT "price_lists_active_check" CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."price_lists"
    ADD CONSTRAINT "price_lists_window_check" CHECK (((valid_to IS NULL) OR (valid_to > valid_from)));

ALTER TABLE "ecomm"."price_lists"
    ADD CONSTRAINT "price_lists_pkey" PRIMARY KEY (price_list_id);

ALTER TABLE "ecomm"."price_lists"
    ADD CONSTRAINT "price_lists_name_key" UNIQUE (name);
