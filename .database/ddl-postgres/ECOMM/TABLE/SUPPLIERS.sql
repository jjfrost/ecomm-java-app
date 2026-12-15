CREATE TABLE "ecomm"."suppliers" (
    "supplier_id" bigint NOT NULL,
    "supplier_code" character varying(40) NOT NULL,
    "supplier_name" character varying(200) NOT NULL,
    "contact_name" character varying(200),
    "contact_email" character varying(320) NOT NULL,
    "contact_phone" character varying(40),
    "supplier_status" character varying(30) NOT NULL,
    "lead_time_days" integer NOT NULL,
    "payment_terms" character varying(100) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."suppliers"
    ADD CONSTRAINT "suppliers_lead_time_check" CHECK ((lead_time_days >= 0));

ALTER TABLE "ecomm"."suppliers"
    ADD CONSTRAINT "suppliers_status_check" CHECK (((supplier_status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'ON_HOLD'::character varying, 'INACTIVE'::character varying])::text[])));

ALTER TABLE "ecomm"."suppliers"
    ADD CONSTRAINT "suppliers_pkey" PRIMARY KEY (supplier_id);

ALTER TABLE "ecomm"."suppliers"
    ADD CONSTRAINT "suppliers_code_key" UNIQUE (supplier_code);
