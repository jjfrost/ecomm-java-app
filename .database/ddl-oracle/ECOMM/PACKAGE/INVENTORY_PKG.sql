CREATE OR REPLACE PACKAGE ECOMM.inventory_pkg AS
    PROCEDURE receive_stock(
        p_inventory_id IN NUMBER,
        p_quantity IN NUMBER,
        p_reference IN VARCHAR2,
        p_performed_by IN VARCHAR2
    );
    PROCEDURE adjust_stock(
        p_inventory_id IN NUMBER,
        p_quantity_delta IN NUMBER,
        p_reason IN VARCHAR2,
        p_performed_by IN VARCHAR2
    );
    FUNCTION reserve_stock(
        p_inventory_id IN NUMBER,
        p_order_id IN NUMBER,
        p_quantity IN NUMBER,
        p_expires_at IN TIMESTAMP,
        p_performed_by IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE release_stock(
        p_reservation_id IN NUMBER,
        p_reason IN VARCHAR2,
        p_performed_by IN VARCHAR2
    );
END inventory_pkg;
/
