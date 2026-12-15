CREATE TABLE "ecomm"."shopping_carts" (
    "cart_id" bigint NOT NULL,
    "customer_id" bigint NOT NULL,
    "status" character varying(20) NOT NULL,
    "coupon_code" character varying(50),
    "expires_at" timestamp with time zone NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."shopping_carts"
    ADD CONSTRAINT "shopping_carts_status_check" CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'CHECKED_OUT'::character varying, 'ABANDONED'::character varying, 'EXPIRED'::character varying])::text[])));

ALTER TABLE "ecomm"."shopping_carts"
    ADD CONSTRAINT "shopping_carts_pkey" PRIMARY KEY (cart_id);
