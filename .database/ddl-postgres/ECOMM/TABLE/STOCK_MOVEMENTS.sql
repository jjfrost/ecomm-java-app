CREATE TABLE "ecomm"."stock_movements" (
    "movement_id" bigint NOT NULL,
    "inventory_id" bigint NOT NULL,
    "movement_type" character varying(30) NOT NULL,
    "quantity" numeric NOT NULL,
    "reference_type" character varying(30),
    "reference_id" bigint,
    "reason" character varying(500),
    "performed_by" character varying(100) NOT NULL,
    "created_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."stock_movements"
    ADD CONSTRAINT "stock_movements_quantity_check" CHECK ((quantity > (0)::numeric));

ALTER TABLE "ecomm"."stock_movements"
    ADD CONSTRAINT "stock_movements_type_check" CHECK (((movement_type)::text = ANY ((ARRAY['RECEIPT'::character varying, 'ADJUSTMENT_INCREASE'::character varying, 'ADJUSTMENT_DECREASE'::character varying, 'RESERVATION'::character varying, 'RELEASE'::character varying, 'SALE'::character varying, 'RETURN'::character varying, 'TRANSFER'::character varying])::text[])));

ALTER TABLE "ecomm"."stock_movements"
    ADD CONSTRAINT "stock_movements_pkey" PRIMARY KEY (movement_id);
