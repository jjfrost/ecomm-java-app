CREATE TABLE "ecomm"."purchase_orders" (
    "purchase_order_id" bigint NOT NULL,
    "po_number" character varying(50) NOT NULL,
    "supplier_id" bigint NOT NULL,
    "warehouse_id" bigint NOT NULL,
    "purchase_order_status" character varying(30) NOT NULL,
    "order_date" date NOT NULL,
    "expected_date" date NOT NULL,
    "subtotal" numeric(19,2) NOT NULL,
    "tax_amount" numeric(19,2) NOT NULL,
    "shipping_amount" numeric(19,2) NOT NULL,
    "total_amount" numeric(19,2) NOT NULL,
    "created_by" character varying(200) NOT NULL,
    "approved_by" character varying(200),
    "approved_at" timestamp with time zone,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_amount_check" CHECK (((subtotal >= (0)::numeric) AND (tax_amount >= (0)::numeric) AND (shipping_amount >= (0)::numeric) AND (total_amount = ((subtotal + tax_amount) + shipping_amount))));

ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_date_check" CHECK ((expected_date >= order_date));

ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_status_check" CHECK (((purchase_order_status)::text = ANY ((ARRAY['DRAFT'::character varying, 'SUBMITTED'::character varying, 'APPROVED'::character varying, 'PARTIALLY_RECEIVED'::character varying, 'RECEIVED'::character varying, 'CLOSED'::character varying, 'CANCELLED'::character varying])::text[])));

ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_pkey" PRIMARY KEY (purchase_order_id);

ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_number_key" UNIQUE (po_number);
