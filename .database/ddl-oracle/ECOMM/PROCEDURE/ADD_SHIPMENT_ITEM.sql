CREATE OR REPLACE PROCEDURE ECOMM.ADD_SHIPMENT_ITEM (
    P_SHIPMENT_ID IN NUMBER,
    P_ORDER_ITEM_ID IN NUMBER,
    P_PRODUCT_ID IN NUMBER,
    P_QUANTITY IN NUMBER
)
AUTHID CURRENT_USER
AS
    V_ORDER_ID NUMBER;
    V_SHIPMENT_STATUS VARCHAR2(30 CHAR);
    V_ITEM_ORDER_ID NUMBER;
    V_ITEM_PRODUCT_ID NUMBER;
    V_ORDERED_QUANTITY NUMBER;
    V_MATCH_COUNT NUMBER;
BEGIN
    IF P_QUANTITY IS NULL OR P_QUANTITY <= 0 THEN
        RAISE_APPLICATION_ERROR(-20486, 'Shipment item quantity must be greater than zero');
    END IF;

    BEGIN
        SELECT ORDER_ID, SHIPMENT_STATUS
          INTO V_ORDER_ID, V_SHIPMENT_STATUS
          FROM ECOMM.SHIPMENTS
         WHERE SHIPMENT_ID = P_SHIPMENT_ID
         FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20486,
                'Shipment ID ' || NVL(TO_CHAR(P_SHIPMENT_ID, 'TM9'), '<NULL>') ||
                ' was not found'
            );
    END;
    IF V_SHIPMENT_STATUS <> 'PENDING' THEN
        RAISE_APPLICATION_ERROR(-20486, 'Items can only be added to a pending shipment');
    END IF;

    BEGIN
        SELECT ORDER_ID, PRODUCT_ID, QUANTITY
          INTO V_ITEM_ORDER_ID, V_ITEM_PRODUCT_ID, V_ORDERED_QUANTITY
          FROM ECOMM.ORDER_ITEMS
         WHERE ORDER_ITEM_ID = P_ORDER_ITEM_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20486,
                'Order item ID ' || NVL(TO_CHAR(P_ORDER_ITEM_ID, 'TM9'), '<NULL>') ||
                ' was not found'
            );
    END;
    IF V_ITEM_ORDER_ID <> V_ORDER_ID OR V_ITEM_PRODUCT_ID <> P_PRODUCT_ID THEN
        RAISE_APPLICATION_ERROR(-20486, 'Shipment item does not match its shipment order');
    END IF;
    IF P_QUANTITY > V_ORDERED_QUANTITY THEN
        RAISE_APPLICATION_ERROR(-20486, 'Shipment quantity exceeds ordered quantity');
    END IF;

    SELECT COUNT(*)
      INTO V_MATCH_COUNT
      FROM ECOMM.SHIPMENT_ITEMS
     WHERE ORDER_ITEM_ID = P_ORDER_ITEM_ID
       AND ROWNUM = 1;
    IF V_MATCH_COUNT > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20486,
            'Order item ID ' || NVL(TO_CHAR(P_ORDER_ITEM_ID, 'TM9'), '<NULL>') ||
            ' is already assigned to a shipment'
        );
    END IF;

    INSERT INTO ECOMM.SHIPMENT_ITEMS (
        SHIPMENT_ITEM_ID,
        SHIPMENT_ID,
        ORDER_ITEM_ID,
        PRODUCT_ID,
        QUANTITY
    )
    VALUES (
        ECOMM.SHIPMENT_ITEM_SEQ.NEXTVAL,
        P_SHIPMENT_ID,
        P_ORDER_ITEM_ID,
        P_PRODUCT_ID,
        P_QUANTITY
    );
END ADD_SHIPMENT_ITEM;
/
