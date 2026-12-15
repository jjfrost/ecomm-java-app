CREATE TABLE "ecomm"."locations" (
    "location_id" bigint NOT NULL,
    "street_address" character varying(200),
    "postal_code" character varying(20),
    "city" character varying(100) NOT NULL,
    "state_province" character varying(100),
    "country_id" character varying(2) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."locations"
    ADD CONSTRAINT "locations_pkey" PRIMARY KEY (location_id);
