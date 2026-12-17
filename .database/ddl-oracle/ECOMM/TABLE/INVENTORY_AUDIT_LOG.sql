CREATE TABLE ECOMM.inventory_audit_log (
    audit_id NUMBER(19) NOT NULL,
    inventory_id NUMBER(19) NOT NULL,
    operation VARCHAR2(20 CHAR) NOT NULL,
    old_quantity_on_hand NUMBER,
    new_quantity_on_hand NUMBER,
    old_quantity_reserved NUMBER,
    new_quantity_reserved NUMBER,
    changed_by VARCHAR2(100 CHAR),
    changed_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT inventory_audit_log_pkey PRIMARY KEY (audit_id),
    CONSTRAINT inventory_audit_log_inventory_fk
        FOREIGN KEY (inventory_id)
        REFERENCES ECOMM.inventory(inventory_id)
) TABLESPACE USERS;
