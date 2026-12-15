CREATE TABLE "ecomm"."customer_addresses" (
    "address_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "address_type" character varying(20) NOT NULL,
    "label" character varying(80) NOT NULL,
    "street" character varying(250) NOT NULL,
    "city" character varying(120) NOT NULL,
    "state" character varying(120),
    "zip" character varying(20) NOT NULL,
    "country_code" character varying(2) NOT NULL,
    "is_default" character(1) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."customer_addresses"
    ADD CONSTRAINT "customer_addresses_country_code_check" CHECK ((char_length((country_code)::text) = 2));

ALTER TABLE "ecomm"."customer_addresses"
    ADD CONSTRAINT "customer_addresses_default_check" CHECK ((is_default = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."customer_addresses"
    ADD CONSTRAINT "customer_addresses_type_check" CHECK (((address_type)::text = ANY ((ARRAY['HOME'::character varying, 'BILLING'::character varying, 'SHIPPING'::character varying, 'OTHER'::character varying])::text[])));

ALTER TABLE "ecomm"."customer_addresses"
    ADD CONSTRAINT "customer_addresses_pkey" PRIMARY KEY (address_id);
