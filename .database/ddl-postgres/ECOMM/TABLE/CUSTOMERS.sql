CREATE TABLE "ecomm"."customers" (
    "customer_id" bigint NOT NULL,
    "name" character varying(100) NOT NULL,
    "email" character varying(100),
    "home_address_street" character varying(100),
    "home_address_city" character varying(50),
    "home_address_zip" character varying(10),
    "created_at" timestamp without time zone,
    "updated_at" timestamp without time zone,
    "is_active" character(1) DEFAULT 'Y'::bpchar
) USING heap;

ALTER TABLE "ecomm"."customers"
    ADD CONSTRAINT "customers_pkey" PRIMARY KEY (customer_id);

ALTER TABLE "ecomm"."customers"
    ADD CONSTRAINT "customers_email_key" UNIQUE (email);
