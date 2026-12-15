CREATE OR REPLACE PROCEDURE ECOMM.CANCEL_SHIPMENT (
    P_SHIPMENT_ID IN NUMBER,
    P_REASON IN VARCHAR2
)
AUTHID CURRENT_USER
AS
    V_STATUS VARCHAR2(30 CHAR);
BEGIN
    IF TRIM(P_REASON) IS NULL THEN
        RAISE_APPLICATION_ERROR(-20491, 'Shipment cancellation reason is required');
    END IF;

    BEGIN
        SELECT SHIPMENT_STATUS
          INTO V_STATUS
          FROM ECOMM.SHIPMENTS
         WHERE SHIPMENT_ID = P_SHIPMENT_ID
         FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20491,
                'Shipment ID ' || NVL(TO_CHAR(P_SHIPMENT_ID, 'TM9'), '<NULL>') ||
                ' was not found'
            );
    END;
    IF V_STATUS NOT IN ('PENDING', 'READY') THEN
        RAISE_APPLICATION_ERROR(
            -20491,
            'Shipment cannot be cancelled in state ' || V_STATUS
        );
    END IF;

    UPDATE ECOMM.SHIPMENTS
       SET SHIPMENT_STATUS = 'CANCELLED',
           UPDATED_AT = SYSTIMESTAMP
     WHERE SHIPMENT_ID = P_SHIPMENT_ID;
END CANCEL_SHIPMENT;
/
