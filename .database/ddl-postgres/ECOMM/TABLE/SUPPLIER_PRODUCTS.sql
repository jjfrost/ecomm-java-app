CREATE TABLE "ecomm"."supplier_products" (
    "supplier_product_id" bigint NOT NULL,
    "supplier_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "supplier_sku" character varying(100) NOT NULL,
    "unit_cost" numeric(19,2) NOT NULL,
    "minimum_order_quantity" integer NOT NULL,
    "lead_time_days" integer NOT NULL,
    "active_flag" character(1) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_active_check" CHECK ((active_flag = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])));

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_cost_check" CHECK ((unit_cost > (0)::numeric));

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_lead_time_check" CHECK ((lead_time_days >= 0));

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_quantity_check" CHECK ((minimum_order_quantity > 0));

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_pkey" PRIMARY KEY (supplier_product_id);

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_supplier_product_key" UNIQUE (supplier_id, product_id);

ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_supplier_sku_key" UNIQUE (supplier_id, supplier_sku);
