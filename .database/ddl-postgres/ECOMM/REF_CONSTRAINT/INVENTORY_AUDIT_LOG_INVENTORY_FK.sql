ALTER TABLE "ecomm"."inventory_audit_log"
    ADD CONSTRAINT "inventory_audit_log_inventory_fk" FOREIGN KEY (inventory_id) REFERENCES ecomm.inventory(inventory_id);
