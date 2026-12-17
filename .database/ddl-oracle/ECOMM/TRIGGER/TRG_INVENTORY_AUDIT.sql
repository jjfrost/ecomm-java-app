CREATE OR REPLACE TRIGGER ECOMM.trg_inventory_audit
AFTER INSERT OR UPDATE OR DELETE ON ECOMM.inventory
FOR EACH ROW
DECLARE
    v_inventory_id NUMBER(19);
    v_operation VARCHAR2(20);
BEGIN
    v_inventory_id := NVL(:NEW.inventory_id, :OLD.inventory_id);
    v_operation := CASE
        WHEN INSERTING THEN 'INSERT'
        WHEN UPDATING THEN 'UPDATE'
        ELSE 'DELETE'
    END;

    INSERT INTO ECOMM.inventory_audit_log (
        audit_id,
        inventory_id,
        operation,
        old_quantity_on_hand,
        new_quantity_on_hand,
        old_quantity_reserved,
        new_quantity_reserved,
        changed_by,
        changed_at
    ) VALUES (
        ECOMM.inventory_audit_seq.NEXTVAL,
        v_inventory_id,
        v_operation,
        :OLD.quantity_on_hand,
        :NEW.quantity_on_hand,
        :OLD.quantity_reserved,
        :NEW.quantity_reserved,
        NVL(SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER'),
            SYS_CONTEXT('USERENV', 'SESSION_USER')),
        CASE
            WHEN SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER') = 'seed-loader'
                THEN TO_TIMESTAMP_TZ(
                    '2025-01-15 12:00:00 +00:00',
                    'YYYY-MM-DD HH24:MI:SS TZH:TZM'
                )
            ELSE SYSTIMESTAMP
        END
    );
END;
/
