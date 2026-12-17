CREATE INDEX inventory_audit_log_inventory_changed_idx
    ON ECOMM.inventory_audit_log (inventory_id, changed_at DESC, audit_id DESC) TABLESPACE USERS;
