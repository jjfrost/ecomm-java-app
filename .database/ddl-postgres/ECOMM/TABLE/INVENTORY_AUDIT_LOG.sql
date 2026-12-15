CREATE TABLE "ecomm"."inventory_audit_log" (
    "audit_id" bigint NOT NULL,
    "inventory_id" bigint NOT NULL,
    "operation" character varying(20) NOT NULL,
    "old_quantity_on_hand" numeric,
    "new_quantity_on_hand" numeric,
    "old_quantity_reserved" numeric,
    "new_quantity_reserved" numeric,
    "changed_by" character varying(100),
    "changed_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."inventory_audit_log"
    ADD CONSTRAINT "inventory_audit_log_pkey" PRIMARY KEY (audit_id);
