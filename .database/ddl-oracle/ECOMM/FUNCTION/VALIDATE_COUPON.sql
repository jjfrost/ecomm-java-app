CREATE OR REPLACE FUNCTION ECOMM.VALIDATE_COUPON (
    P_COUPON_CODE IN VARCHAR2,
    P_CUSTOMER_ID IN NUMBER,
    P_SUBTOTAL IN NUMBER,
    P_AS_OF IN TIMESTAMP WITH TIME ZONE
) RETURN NUMBER
AUTHID CURRENT_USER
AS
    V_CODE VARCHAR2(32767) := UPPER(TRIM(P_COUPON_CODE));
    V_AS_OF TIMESTAMP WITH TIME ZONE := COALESCE(P_AS_OF, SYSTIMESTAMP);
    V_CUSTOMER_COUNT NUMBER;
    V_ORDER_COUNT NUMBER;
    V_CUSTOMER_USES NUMBER;
    V_NUMBER NUMBER;
    V_RULE_MATCHES BOOLEAN;
    V_ALL_RULES_MATCH BOOLEAN;
    V_EXPECTED_FIRST_ORDER BOOLEAN;
    E_NUMERIC_OVERFLOW EXCEPTION;
    PRAGMA EXCEPTION_INIT(E_NUMERIC_OVERFLOW, -1426);

    FUNCTION DECIMAL_NUMBER(P_TEXT IN VARCHAR2) RETURN NUMBER IS
        V_TEXT VARCHAR2(500) := TRIM(P_TEXT);
        V_DOT PLS_INTEGER := INSTR(V_TEXT, '.');
        V_SIGN NUMBER := CASE WHEN SUBSTR(V_TEXT, 1, 1) = '-' THEN -1 ELSE 1 END;
        V_INTEGER_TEXT VARCHAR2(500);
        V_INTEGER NUMBER;
        V_FRACTION NUMBER := 0;
        V_FACTOR NUMBER := 0.1;
    BEGIN
        IF V_DOT = 0 THEN
            RETURN TO_NUMBER(V_TEXT);
        END IF;
        V_INTEGER_TEXT := SUBSTR(V_TEXT, 1, V_DOT - 1);
        IF V_INTEGER_TEXT IS NULL OR V_INTEGER_TEXT IN ('+', '-') THEN
            V_INTEGER_TEXT := V_INTEGER_TEXT || '0';
        END IF;
        V_INTEGER := TO_NUMBER(V_INTEGER_TEXT);
        FOR I IN V_DOT + 1 .. LENGTH(V_TEXT) LOOP
            V_FRACTION := V_FRACTION + TO_NUMBER(SUBSTR(V_TEXT, I, 1)) * V_FACTOR;
            V_FACTOR := V_FACTOR / 10;
        END LOOP;
        RETURN V_INTEGER + V_SIGN * V_FRACTION;
    END DECIMAL_NUMBER;
BEGIN
    -- Inferred eligibility policy: the source snapshot contains no executable implementation.
    IF V_CODE IS NULL OR P_SUBTOTAL IS NULL OR P_SUBTOTAL < 0 OR P_CUSTOMER_ID IS NULL THEN
        RETURN 0;
    END IF;

    SELECT COUNT(*)
      INTO V_CUSTOMER_COUNT
      FROM ECOMM.CUSTOMERS
     WHERE CUSTOMER_ID = P_CUSTOMER_ID
       AND IS_ACTIVE = 'Y';
    IF V_CUSTOMER_COUNT = 0 THEN
        RETURN 0;
    END IF;

    SELECT COUNT(*)
      INTO V_ORDER_COUNT
      FROM ECOMM.ORDERS
     WHERE CUSTOMER_ID = P_CUSTOMER_ID;

    FOR V_COUPON IN (
        SELECT COUPON.COUPON_ID, COUPON.PROMOTION_ID, COUPON.PER_CUSTOMER_LIMIT
          FROM ECOMM.COUPONS COUPON
          JOIN ECOMM.PROMOTIONS PROMOTION
            ON PROMOTION.PROMOTION_ID = COUPON.PROMOTION_ID
         WHERE UPPER(COUPON.CODE) = V_CODE
           AND COUPON.IS_ACTIVE = 'Y'
           AND PROMOTION.IS_ACTIVE = 'Y'
           AND COUPON.VALID_FROM <= V_AS_OF
           AND COUPON.VALID_TO > V_AS_OF
           AND PROMOTION.VALID_FROM <= V_AS_OF
           AND PROMOTION.VALID_TO > V_AS_OF
           AND (COUPON.USAGE_LIMIT IS NULL OR COUPON.USAGE_COUNT < COUPON.USAGE_LIMIT)
           AND (PROMOTION.USAGE_LIMIT IS NULL OR PROMOTION.USAGE_COUNT < PROMOTION.USAGE_LIMIT)
         ORDER BY PROMOTION.PRIORITY DESC, PROMOTION.PROMOTION_ID, COUPON.COUPON_ID
    ) LOOP
        V_ALL_RULES_MATCH := TRUE;
        IF V_COUPON.PER_CUSTOMER_LIMIT IS NOT NULL THEN
            -- CHECKED_OUT carts are the only available per-customer coupon-use evidence.
            SELECT COUNT(*)
              INTO V_CUSTOMER_USES
              FROM ECOMM.SHOPPING_CARTS
             WHERE CUSTOMER_ID = P_CUSTOMER_ID
               AND STATUS = 'CHECKED_OUT'
               AND UPPER(COUPON_CODE) = V_CODE;
            IF V_CUSTOMER_USES >= V_COUPON.PER_CUSTOMER_LIMIT THEN
                V_ALL_RULES_MATCH := FALSE;
            END IF;
        END IF;

        IF V_ALL_RULES_MATCH THEN
            FOR V_RULE IN (
                SELECT RULE_TYPE, RULE_OPERATOR, RULE_VALUE
                  FROM ECOMM.PROMOTION_RULES
                 WHERE PROMOTION_ID = V_COUPON.PROMOTION_ID
                 ORDER BY PROMOTION_RULE_ID
            ) LOOP
                V_RULE_MATCHES := FALSE;
                IF V_RULE.RULE_TYPE = 'MINIMUM_SUBTOTAL' THEN
                    IF REGEXP_LIKE(
                        TRIM(V_RULE.RULE_VALUE),
                        '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$', 'c'
                    ) THEN
                        V_NUMBER := DECIMAL_NUMBER(V_RULE.RULE_VALUE);
                        V_RULE_MATCHES := CASE V_RULE.RULE_OPERATOR
                            WHEN 'EQUALS' THEN P_SUBTOTAL = V_NUMBER
                            WHEN 'NOT_EQUALS' THEN P_SUBTOTAL <> V_NUMBER
                            WHEN 'GREATER_THAN' THEN P_SUBTOTAL > V_NUMBER
                            WHEN 'GREATER_THAN_OR_EQUAL' THEN P_SUBTOTAL >= V_NUMBER
                            WHEN 'LESS_THAN' THEN P_SUBTOTAL < V_NUMBER
                            WHEN 'IN' THEN
                                INSTR(
                                    ',' || REGEXP_REPLACE(V_RULE.RULE_VALUE, '[[:space:]]', '') || ',',
                                    ',' || TO_CHAR(P_SUBTOTAL, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,''') || ','
                                ) > 0
                            ELSE FALSE
                        END;
                    END IF;
                ELSIF V_RULE.RULE_TYPE = 'FIRST_ORDER' THEN
                    V_EXPECTED_FIRST_ORDER := CASE
                        WHEN UPPER(TRIM(V_RULE.RULE_VALUE)) IN ('Y', 'YES', 'TRUE', '1') THEN TRUE
                        ELSE FALSE
                    END;
                    V_RULE_MATCHES := CASE V_RULE.RULE_OPERATOR
                        WHEN 'EQUALS' THEN (V_ORDER_COUNT = 0) = V_EXPECTED_FIRST_ORDER
                        WHEN 'NOT_EQUALS' THEN (V_ORDER_COUNT = 0) <> V_EXPECTED_FIRST_ORDER
                        ELSE FALSE
                    END;
                END IF;

                -- Product, quantity, and segment rules lack provable context in this signature.
                IF V_RULE_MATCHES IS NULL OR NOT V_RULE_MATCHES THEN
                    V_ALL_RULES_MATCH := FALSE;
                    EXIT;
                END IF;
            END LOOP;
        END IF;

        IF V_ALL_RULES_MATCH THEN
            RETURN 1;
        END IF;
    END LOOP;
    RETURN 0;
EXCEPTION
    WHEN VALUE_ERROR OR INVALID_NUMBER OR E_NUMERIC_OVERFLOW THEN
        RETURN 0;
END VALIDATE_COUPON;
/
