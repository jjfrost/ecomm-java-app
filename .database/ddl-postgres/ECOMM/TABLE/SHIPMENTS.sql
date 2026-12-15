CREATE TABLE "ecomm"."shipments" (
    "shipment_id" bigint NOT NULL,
    "order_id" bigint NOT NULL,
    "warehouse_id" bigint NOT NULL,
    "carrier_code" character varying(40) NOT NULL,
    "service_level" character varying(50) NOT NULL,
    "tracking_number" character varying(100),
    "shipment_status" character varying(30) NOT NULL,
    "shipped_at" timestamp with time zone,
    "estimated_delivery_at" timestamp with time zone,
    "delivered_at" timestamp with time zone,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."shipments"
    ADD CONSTRAINT "shipments_status_check" CHECK (((shipment_status)::text = ANY ((ARRAY['PENDING'::character varying, 'READY'::character varying, 'SHIPPED'::character varying, 'IN_TRANSIT'::character varying, 'DELIVERED'::character varying, 'EXCEPTION'::character varying, 'CANCELLED'::character varying])::text[])));

ALTER TABLE "ecomm"."shipments"
    ADD CONSTRAINT "shipments_pkey" PRIMARY KEY (shipment_id);

ALTER TABLE "ecomm"."shipments"
    ADD CONSTRAINT "shipments_tracking_number_key" UNIQUE (tracking_number);
