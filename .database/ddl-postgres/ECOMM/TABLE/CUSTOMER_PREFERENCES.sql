CREATE TABLE "ecomm"."customer_preferences" (
    "preference_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "preference_key" character varying(80) NOT NULL,
    "preference_value" character varying(500) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."customer_preferences"
    ADD CONSTRAINT "customer_preferences_pkey" PRIMARY KEY (preference_id);

ALTER TABLE "ecomm"."customer_preferences"
    ADD CONSTRAINT "customer_preferences_customer_key" UNIQUE (customer_id, preference_key);
