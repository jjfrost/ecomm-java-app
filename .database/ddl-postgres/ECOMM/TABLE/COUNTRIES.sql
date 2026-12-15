CREATE TABLE "ecomm"."countries" (
    "country_id" character varying(2) NOT NULL,
    "country_name" character varying(100) NOT NULL,
    "region_id" bigint NOT NULL
) USING heap;

ALTER TABLE "ecomm"."countries"
    ADD CONSTRAINT "countries_pkey" PRIMARY KEY (country_id);
