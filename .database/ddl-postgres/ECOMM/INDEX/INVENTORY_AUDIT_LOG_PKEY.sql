-- Extract artifact: created by constraint inventory_audit_log_pkey in ECOMM\TABLE\INVENTORY_AUDIT_LOG.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX inventory_audit_log_pkey ON ecomm.inventory_audit_log USING btree (audit_id);
