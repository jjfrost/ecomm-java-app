CREATE TABLE "ecomm"."product_images" (
    "image_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "image_url" character varying(1000) NOT NULL,
    "alt_text" character varying(250) NOT NULL,
    "sort_order" integer NOT NULL,
    "is_primary" character(1) NOT NULL
) USING heap;

ALTER TABLE "ecomm"."product_images"
    ADD CONSTRAINT "product_images_primary_check" CHECK ((is_primary = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."product_images"
    ADD CONSTRAINT "product_images_sort_order_check" CHECK ((sort_order >= 0));

ALTER TABLE "ecomm"."product_images"
    ADD CONSTRAINT "product_images_pkey" PRIMARY KEY (image_id);
