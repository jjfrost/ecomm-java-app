CREATE TABLE "ecomm"."regions" (
    "region_id" bigint NOT NULL,
    "region_name" character varying(100) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."regions"
    ADD CONSTRAINT "regions_pkey" PRIMARY KEY (region_id);

ALTER TABLE "ecomm"."regions"
    ADD CONSTRAINT "regions_name_key" UNIQUE (region_name);
