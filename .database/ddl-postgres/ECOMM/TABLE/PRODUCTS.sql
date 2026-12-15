CREATE TABLE "ecomm"."products" (
    "product_id" bigint NOT NULL,
    "sku" character varying(50) NOT NULL,
    "name" character varying(200) NOT NULL,
    "description" character varying(1000),
    "price" numeric(10,2) NOT NULL,
    "is_active" character(1) DEFAULT 'Y'::bpchar NOT NULL,
    "created_at" timestamp without time zone,
    "updated_at" timestamp without time zone,
    "category_id" bigint
) USING heap;

ALTER TABLE "ecomm"."products"
    ADD CONSTRAINT "products_is_active_check" CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."products"
    ADD CONSTRAINT "products_price_check" CHECK ((price >= (0)::numeric));

ALTER TABLE "ecomm"."products"
    ADD CONSTRAINT "products_pkey" PRIMARY KEY (product_id);

ALTER TABLE "ecomm"."products"
    ADD CONSTRAINT "products_sku_key" UNIQUE (sku);
