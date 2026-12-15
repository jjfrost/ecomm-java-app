CREATE TABLE "ecomm"."categories" (
    "category_id" bigint NOT NULL,
    "category_name" character varying(100) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."categories"
    ADD CONSTRAINT "categories_pkey" PRIMARY KEY (category_id);
