CREATE TABLE "ecomm"."inventory_reservations" (
    "reservation_id" bigint NOT NULL,
    "inventory_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "quantity" numeric NOT NULL,
    "status" character varying(20) NOT NULL,
    "expires_at" timestamp with time zone,
    "created_at" timestamp with time zone NOT NULL,
    "released_at" timestamp with time zone
) USING heap;

ALTER TABLE "ecomm"."inventory_reservations"
    ADD CONSTRAINT "inventory_reservations_quantity_check" CHECK ((quantity > (0)::numeric));

ALTER TABLE "ecomm"."inventory_reservations"
    ADD CONSTRAINT "inventory_reservations_status_check" CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'RELEASED'::character varying, 'CONSUMED'::character varying, 'EXPIRED'::character varying])::text[])));

ALTER TABLE "ecomm"."inventory_reservations"
    ADD CONSTRAINT "inventory_reservations_pkey" PRIMARY KEY (reservation_id);
