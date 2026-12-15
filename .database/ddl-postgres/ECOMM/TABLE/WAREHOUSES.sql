CREATE TABLE "ecomm"."warehouses" (
    "warehouse_id" bigint NOT NULL,
    "warehouse_code" character varying(30) NOT NULL,
    "warehouse_name" character varying(100) NOT NULL,
    "location" character varying(255) NOT NULL,
    "capacity" integer NOT NULL,
    "status" character varying(20) NOT NULL,
    "created_at" timestamp with time zone NOT NULL,
    "updated_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."warehouses"
    ADD CONSTRAINT "warehouses_capacity_check" CHECK ((capacity >= 0));

ALTER TABLE "ecomm"."warehouses"
    ADD CONSTRAINT "warehouses_status_check" CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'INACTIVE'::character varying, 'MAINTENANCE'::character varying])::text[])));

ALTER TABLE "ecomm"."warehouses"
    ADD CONSTRAINT "warehouses_pkey" PRIMARY KEY (warehouse_id);

ALTER TABLE "ecomm"."warehouses"
    ADD CONSTRAINT "warehouses_code_key" UNIQUE (warehouse_code);
