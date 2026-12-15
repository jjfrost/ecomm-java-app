CREATE TABLE "ecomm"."order_status_history" (
    "history_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "previous_status" character varying(20),
    "new_status" character varying(20) NOT NULL,
    "changed_at" timestamp with time zone NOT NULL,
    "changed_by" character varying(100) NOT NULL,
    "notes" character varying(500)
) USING heap;

ALTER TABLE "ecomm"."order_status_history"
    ADD CONSTRAINT "order_status_history_new_check" CHECK (((new_status)::text = ANY ((ARRAY['PENDING'::character varying, 'CONFIRMED'::character varying, 'PROCESSING'::character varying, 'SHIPPED'::character varying, 'DELIVERED'::character varying, 'CANCELLED'::character varying])::text[])));

ALTER TABLE "ecomm"."order_status_history"
    ADD CONSTRAINT "order_status_history_previous_check" CHECK (((previous_status IS NULL) OR ((previous_status)::text = ANY ((ARRAY['PENDING'::character varying, 'CONFIRMED'::character varying, 'PROCESSING'::character varying, 'SHIPPED'::character varying, 'DELIVERED'::character varying, 'CANCELLED'::character varying])::text[]))));

ALTER TABLE "ecomm"."order_status_history"
    ADD CONSTRAINT "order_status_history_pkey" PRIMARY KEY (history_id);
