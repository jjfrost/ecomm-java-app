CREATE OR REPLACE FUNCTION ECOMM.GET_EFFECTIVE_PRICE (
    P_PRODUCT_ID IN NUMBER,
    P_QUANTITY IN NUMBER,
    P_CUSTOMER_ID IN NUMBER,
    P_COUPON_CODE IN VARCHAR2,
    P_AS_OF IN TIMESTAMP WITH TIME ZONE
) RETURN NUMBER
AUTHID CURRENT_USER
AS
    V_AS_OF TIMESTAMP WITH TIME ZONE := COALESCE(P_AS_OF, SYSTIMESTAMP);
    V_COUPON_CODE VARCHAR2(32767) := UPPER(TRIM(P_COUPON_CODE));
    V_BASE_PRICE NUMBER;
    V_SUBTOTAL NUMBER;
    V_RULE_MATCHES BOOLEAN;
    V_ALL_RULES_MATCH BOOLEAN;
    V_NUMERIC_VALUE NUMBER;
    V_FIRST_ORDER BOOLEAN;
    V_EXPECTED_FIRST_ORDER BOOLEAN;
    V_ORDER_COUNT NUMBER;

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

    FUNCTION TEXT_EQUALS(P_VALUE IN VARCHAR2, P_EXPECTED IN VARCHAR2) RETURN BOOLEAN IS
    BEGIN
        IF P_VALUE IS NULL THEN
            RETURN NULL;
        ELSIF P_EXPECTED IS NULL THEN
            RETURN FALSE;
        END IF;
        RETURN P_VALUE = P_EXPECTED;
    END TEXT_EQUALS;

    FUNCTION IN_CSV(P_VALUE IN VARCHAR2, P_LIST IN VARCHAR2) RETURN BOOLEAN IS
    BEGIN
        IF P_VALUE IS NULL THEN
            RETURN NULL;
        END IF;
        RETURN INSTR(
            ',' || REGEXP_REPLACE(P_LIST, '[[:space:]]', '') || ',',
            ',' || P_VALUE || ','
        ) > 0;
    END IN_CSV;
BEGIN
    IF P_QUANTITY IS NULL OR P_QUANTITY <= 0 THEN
        RAISE_APPLICATION_ERROR(-20016, 'Pricing quantity must be greater than zero');
    END IF;

    BEGIN
        SELECT PRICE
          INTO V_BASE_PRICE
          FROM (
              SELECT ITEM.PRICE
                FROM ECOMM.PRICE_LIST_ITEMS ITEM
                JOIN ECOMM.PRICE_LISTS PLIST
                  ON PLIST.PRICE_LIST_ID = ITEM.PRICE_LIST_ID
               WHERE ITEM.PRODUCT_ID = P_PRODUCT_ID
                 AND ITEM.MINIMUM_QUANTITY <= P_QUANTITY
                 AND ITEM.VALID_FROM <= V_AS_OF
                 AND (ITEM.VALID_TO IS NULL OR ITEM.VALID_TO > V_AS_OF)
                 AND PLIST.IS_ACTIVE = 'Y'
                 AND PLIST.VALID_FROM <= V_AS_OF
                 AND (PLIST.VALID_TO IS NULL OR PLIST.VALID_TO > V_AS_OF)
               ORDER BY PLIST.PRIORITY DESC, ITEM.MINIMUM_QUANTITY DESC, ITEM.PRICE_LIST_ITEM_ID
          )
         WHERE ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20016,
                'No effective price was found for product ID ' ||
                NVL(TO_CHAR(P_PRODUCT_ID), '<NULL>'));
    END;

    V_SUBTOTAL := V_BASE_PRICE * P_QUANTITY;

    FOR V_PROMOTION IN (
        SELECT PROMOTION.PROMOTION_ID, PROMOTION.DISCOUNT_TYPE,
               PROMOTION.DISCOUNT_VALUE, PROMOTION.PRIORITY
          FROM ECOMM.PROMOTIONS PROMOTION
         WHERE PROMOTION.IS_ACTIVE = 'Y'
           AND PROMOTION.VALID_FROM <= V_AS_OF
           AND PROMOTION.VALID_TO > V_AS_OF
           AND (
               PROMOTION.USAGE_LIMIT IS NULL
               OR PROMOTION.USAGE_COUNT < PROMOTION.USAGE_LIMIT
           )
           AND (
               (
                   V_COUPON_CODE IS NULL
                   AND NOT EXISTS (
                       SELECT 1
                         FROM ECOMM.COUPONS COUPON
                        WHERE COUPON.PROMOTION_ID = PROMOTION.PROMOTION_ID
                   )
               )
               OR (
                   V_COUPON_CODE IS NOT NULL
                   AND EXISTS (
                       SELECT 1
                         FROM ECOMM.COUPONS COUPON
                        WHERE COUPON.PROMOTION_ID = PROMOTION.PROMOTION_ID
                          AND UPPER(COUPON.CODE) = V_COUPON_CODE
                          AND COUPON.IS_ACTIVE = 'Y'
                          AND COUPON.VALID_FROM <= V_AS_OF
                          AND COUPON.VALID_TO > V_AS_OF
                          AND (
                              COUPON.USAGE_LIMIT IS NULL
                              OR COUPON.USAGE_COUNT < COUPON.USAGE_LIMIT
                          )
                   )
               )
           )
         ORDER BY PROMOTION.PRIORITY DESC, PROMOTION.PROMOTION_ID
    ) LOOP
        V_ALL_RULES_MATCH := TRUE;

        FOR V_RULE IN (
            SELECT RULE_TYPE, RULE_OPERATOR, RULE_VALUE
              FROM ECOMM.PROMOTION_RULES
             WHERE PROMOTION_ID = V_PROMOTION.PROMOTION_ID
             ORDER BY PROMOTION_RULE_ID
        ) LOOP
            V_RULE_MATCHES := FALSE;

            IF V_RULE.RULE_TYPE IN ('MINIMUM_SUBTOTAL', 'MINIMUM_QUANTITY') THEN
                IF REGEXP_LIKE(
                    TRIM(V_RULE.RULE_VALUE),
                    '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$', 'c'
                ) THEN
                    V_NUMERIC_VALUE := DECIMAL_NUMBER(V_RULE.RULE_VALUE);
                    V_RULE_MATCHES := CASE V_RULE.RULE_OPERATOR
                        WHEN 'EQUALS' THEN
                            CASE V_RULE.RULE_TYPE
                                WHEN 'MINIMUM_SUBTOTAL' THEN V_SUBTOTAL = V_NUMERIC_VALUE
                                ELSE P_QUANTITY = V_NUMERIC_VALUE
                            END
                        WHEN 'NOT_EQUALS' THEN
                            CASE V_RULE.RULE_TYPE
                                WHEN 'MINIMUM_SUBTOTAL' THEN V_SUBTOTAL <> V_NUMERIC_VALUE
                                ELSE P_QUANTITY <> V_NUMERIC_VALUE
                            END
                        WHEN 'GREATER_THAN' THEN
                            CASE V_RULE.RULE_TYPE
                                WHEN 'MINIMUM_SUBTOTAL' THEN V_SUBTOTAL > V_NUMERIC_VALUE
                                ELSE P_QUANTITY > V_NUMERIC_VALUE
                            END
                        WHEN 'GREATER_THAN_OR_EQUAL' THEN
                            CASE V_RULE.RULE_TYPE
                                WHEN 'MINIMUM_SUBTOTAL' THEN V_SUBTOTAL >= V_NUMERIC_VALUE
                                ELSE P_QUANTITY >= V_NUMERIC_VALUE
                            END
                        WHEN 'LESS_THAN' THEN
                            CASE V_RULE.RULE_TYPE
                                WHEN 'MINIMUM_SUBTOTAL' THEN V_SUBTOTAL < V_NUMERIC_VALUE
                                ELSE P_QUANTITY < V_NUMERIC_VALUE
                            END
                        WHEN 'IN' THEN
                            CASE V_RULE.RULE_TYPE
                                WHEN 'MINIMUM_SUBTOTAL' THEN IN_CSV(
                                    TO_CHAR(V_SUBTOTAL, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''),
                                    V_RULE.RULE_VALUE
                                )
                                ELSE IN_CSV(
                                    TO_CHAR(P_QUANTITY, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''),
                                    V_RULE.RULE_VALUE
                                )
                            END
                        ELSE FALSE
                    END;
                END IF;
            ELSIF V_RULE.RULE_TYPE = 'PRODUCT' THEN
                V_RULE_MATCHES := CASE V_RULE.RULE_OPERATOR
                    WHEN 'EQUALS' THEN TEXT_EQUALS(
                        TO_CHAR(P_PRODUCT_ID, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''),
                        TRIM(V_RULE.RULE_VALUE)
                    )
                    WHEN 'NOT_EQUALS' THEN NOT TEXT_EQUALS(
                        TO_CHAR(P_PRODUCT_ID, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''),
                        TRIM(V_RULE.RULE_VALUE)
                    )
                    WHEN 'IN' THEN IN_CSV(
                        TO_CHAR(P_PRODUCT_ID, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''),
                        V_RULE.RULE_VALUE
                    )
                    ELSE FALSE
                END;
            ELSIF V_RULE.RULE_TYPE = 'FIRST_ORDER' THEN
                SELECT COUNT(*)
                  INTO V_ORDER_COUNT
                  FROM ECOMM.ORDERS
                 WHERE CUSTOMER_ID = P_CUSTOMER_ID;
                V_FIRST_ORDER := P_CUSTOMER_ID IS NOT NULL AND V_ORDER_COUNT = 0;
                V_EXPECTED_FIRST_ORDER := CASE
                    WHEN UPPER(TRIM(V_RULE.RULE_VALUE)) IN ('Y', 'YES', 'TRUE', '1') THEN TRUE
                    ELSE FALSE
                END;
                V_RULE_MATCHES := CASE V_RULE.RULE_OPERATOR
                    WHEN 'EQUALS' THEN V_FIRST_ORDER = V_EXPECTED_FIRST_ORDER
                    WHEN 'NOT_EQUALS' THEN V_FIRST_ORDER <> V_EXPECTED_FIRST_ORDER
                    ELSE FALSE
                END;
            END IF;

            IF NOT V_RULE_MATCHES THEN
                V_ALL_RULES_MATCH := FALSE;
                EXIT;
            END IF;
        END LOOP;

        IF V_ALL_RULES_MATCH THEN
            IF V_PROMOTION.DISCOUNT_TYPE = 'PERCENTAGE' THEN
                RETURN ROUND(
                    GREATEST(0, V_BASE_PRICE - (V_BASE_PRICE * V_PROMOTION.DISCOUNT_VALUE / 100)),
                    2
                );
            END IF;
            RETURN ROUND(GREATEST(0, V_BASE_PRICE - V_PROMOTION.DISCOUNT_VALUE), 2);
        END IF;
    END LOOP;

    RETURN ROUND(V_BASE_PRICE, 2);
END GET_EFFECTIVE_PRICE;
/
