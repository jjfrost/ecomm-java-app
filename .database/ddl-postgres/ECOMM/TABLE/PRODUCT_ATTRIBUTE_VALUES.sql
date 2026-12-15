CREATE TABLE "ecomm"."product_attribute_values" (
    "value_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "attribute_id" bigint NOT NULL,
    "attribute_value" character varying(1000) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."product_attribute_values"
    ADD CONSTRAINT "product_attribute_values_pkey" PRIMARY KEY (value_id);

ALTER TABLE "ecomm"."product_attribute_values"
    ADD CONSTRAINT "product_attribute_values_product_attribute_key" UNIQUE (product_id, attribute_id);
