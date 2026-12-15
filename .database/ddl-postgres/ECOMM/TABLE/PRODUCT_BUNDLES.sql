CREATE TABLE "ecomm"."product_bundles" (
    "bundle_id" bigint NOT NULL,
    "bundle_name" character varying(200) NOT NULL,
    "description" character varying(2000),
    "price" numeric(19,2) NOT NULL,
    "is_active" character(1) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."product_bundles"
    ADD CONSTRAINT "product_bundles_active_check" CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."product_bundles"
    ADD CONSTRAINT "product_bundles_price_check" CHECK ((price >= (0)::numeric));

ALTER TABLE "ecomm"."product_bundles"
    ADD CONSTRAINT "product_bundles_pkey" PRIMARY KEY (bundle_id);
