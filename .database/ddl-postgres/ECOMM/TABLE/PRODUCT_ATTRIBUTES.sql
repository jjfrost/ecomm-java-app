CREATE TABLE "ecomm"."product_attributes" (
    "attribute_id" bigint NOT NULL,
    "attribute_name" character varying(120) NOT NULL,
    "data_type" character varying(20) NOT NULL,
    "is_required" character(1) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."product_attributes"
    ADD CONSTRAINT "product_attributes_data_type_check" CHECK (((data_type)::text = ANY ((ARRAY['TEXT'::character varying, 'NUMBER'::character varying, 'BOOLEAN'::character varying, 'DATE'::character varying])::text[])));

ALTER TABLE "ecomm"."product_attributes"
    ADD CONSTRAINT "product_attributes_required_check" CHECK ((is_required = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."product_attributes"
    ADD CONSTRAINT "product_attributes_pkey" PRIMARY KEY (attribute_id);
