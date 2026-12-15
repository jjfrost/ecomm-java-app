CREATE TABLE "ecomm"."inventory" (
    "inventory_id" bigint NOT NULL,
    "product_id" bigint NOT NULL,
    "quantity_on_hand" numeric(10,2) DEFAULT 0,
    "quantity_reserved" numeric(10,2) DEFAULT 0,
    "reorder_level" numeric(10,2) DEFAULT 0,
    "maximum_stock" numeric(10,2) DEFAULT 1000,
    "location" character varying(50),
    "last_updated" timestamp without time zone,
    "created_at" timestamp without time zone
) USING heap;

ALTER TABLE "ecomm"."inventory"
    ADD CONSTRAINT "inventory_pkey" PRIMARY KEY (inventory_id);
