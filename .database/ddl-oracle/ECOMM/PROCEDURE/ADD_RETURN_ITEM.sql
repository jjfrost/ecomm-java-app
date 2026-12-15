CREATE OR REPLACE PROCEDURE ECOMM.ADD_RETURN_ITEM (
    P_RETURN_REQUEST_ID IN NUMBER,
    P_ORDER_ITEM_ID IN NUMBER,
    P_PRODUCT_ID IN NUMBER,
    P_QUANTITY IN NUMBER
)
AUTHID CURRENT_USER
AS
    V_ORDER_ID NUMBER;
    V_RETURN_STATUS VARCHAR2(30 CHAR);
    V_ITEM_ORDER_ID NUMBER;
    V_ITEM_PRODUCT_ID NUMBER;
    V_ORDERED_QUANTITY NUMBER;
    V_MATCH_COUNT NUMBER;
BEGIN
    IF P_QUANTITY IS NULL OR P_QUANTITY <= 0 THEN
        RAISE_APPLICATION_ERROR(-20500, 'Return item quantity must be greater than zero');
    END IF;

    BEGIN
        SELECT ORDER_ID, RETURN_STATUS
          INTO V_ORDER_ID, V_RETURN_STATUS
          FROM ECOMM.RETURN_REQUESTS
         WHERE RETURN_REQUEST_ID = P_RETURN_REQUEST_ID
         FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20500,
                'Return request ID ' || NVL(TO_CHAR(P_RETURN_REQUEST_ID, 'TM9'), '<NULL>') ||
                ' was not found'
            );
    END;
    IF V_RETURN_STATUS <> 'REQUESTED' THEN
        RAISE_APPLICATION_ERROR(-20500, 'Items can only be added to a requested return');
    END IF;

    BEGIN
        SELECT ORDER_ID, PRODUCT_ID, QUANTITY
          INTO V_ITEM_ORDER_ID, V_ITEM_PRODUCT_ID, V_ORDERED_QUANTITY
          FROM ECOMM.ORDER_ITEMS
         WHERE ORDER_ITEM_ID = P_ORDER_ITEM_ID;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20500,
                'Order item ID ' || NVL(TO_CHAR(P_ORDER_ITEM_ID, 'TM9'), '<NULL>') ||
                ' was not found'
            );
    END;
    IF V_ITEM_ORDER_ID <> V_ORDER_ID OR V_ITEM_PRODUCT_ID <> P_PRODUCT_ID THEN
        RAISE_APPLICATION_ERROR(-20500, 'Return item does not match its return order');
    END IF;
    IF P_QUANTITY > V_ORDERED_QUANTITY THEN
        RAISE_APPLICATION_ERROR(-20500, 'Return quantity exceeds ordered quantity');
    END IF;

    SELECT COUNT(*)
      INTO V_MATCH_COUNT
      FROM ECOMM.RETURN_ITEMS
     WHERE RETURN_REQUEST_ID = P_RETURN_REQUEST_ID
       AND ORDER_ITEM_ID = P_ORDER_ITEM_ID
       AND ROWNUM = 1;
    IF V_MATCH_COUNT > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20500,
            'Order item ID ' || NVL(TO_CHAR(P_ORDER_ITEM_ID, 'TM9'), '<NULL>') ||
            ' already belongs to this return'
        );
    END IF;

    INSERT INTO ECOMM.RETURN_ITEMS (
        RETURN_ITEM_ID,
        RETURN_REQUEST_ID,
        ORDER_ITEM_ID,
        PRODUCT_ID,
        QUANTITY,
        ITEM_CONDITION,
        DISPOSITION,
        REFUND_AMOUNT
    )
    VALUES (
        ECOMM.RETURN_ITEM_SEQ.NEXTVAL,
        P_RETURN_REQUEST_ID,
        P_ORDER_ITEM_ID,
        P_PRODUCT_ID,
        P_QUANTITY,
        NULL,
        'PENDING',
        NULL
    );
END ADD_RETURN_ITEM;
/
