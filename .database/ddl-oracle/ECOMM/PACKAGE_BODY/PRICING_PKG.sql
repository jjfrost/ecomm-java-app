CREATE OR REPLACE PACKAGE BODY ECOMM.pricing_pkg AS
    FUNCTION validate_coupon(
        p_coupon_code IN VARCHAR2,
        p_customer_id IN NUMBER,
        p_subtotal IN NUMBER,
        p_as_of IN TIMESTAMP
    ) RETURN NUMBER IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*)
          INTO v_count
          FROM coupons c
          JOIN promotions p
            ON p.promotion_id = c.promotion_id
         WHERE UPPER(c.code) = UPPER(p_coupon_code)
           AND c.is_active = 'Y'
           AND p.is_active = 'Y'
           AND p_as_of BETWEEN c.valid_from AND c.valid_to
           AND p_as_of BETWEEN p.valid_from AND p.valid_to
           AND (c.usage_limit IS NULL OR c.usage_count < c.usage_limit)
           AND (p.usage_limit IS NULL OR p.usage_count < p.usage_limit)
           AND NOT EXISTS (
               SELECT 1
                 FROM promotion_rules r
                WHERE r.promotion_id = p.promotion_id
                  AND r.rule_type = 'MINIMUM_SUBTOTAL'
                  AND p_subtotal < TO_NUMBER(r.rule_value)
           );
        RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
    EXCEPTION
        WHEN VALUE_ERROR THEN
            RETURN 0;
    END validate_coupon;

    FUNCTION get_effective_price(
        p_product_id IN NUMBER,
        p_quantity IN NUMBER,
        p_customer_id IN NUMBER,
        p_coupon_code IN VARCHAR2,
        p_as_of IN TIMESTAMP
    ) RETURN NUMBER IS
        v_price NUMBER;
        v_discount_type VARCHAR2(30);
        v_discount_value NUMBER;
    BEGIN
        SELECT price
          INTO v_price
          FROM products
         WHERE product_id = p_product_id
           AND is_active = 'Y';

        BEGIN
            SELECT candidate.price
              INTO v_price
              FROM (
                    SELECT pli.price
                      FROM price_list_items pli
                      JOIN price_lists pl
                        ON pl.price_list_id = pli.price_list_id
                     WHERE pli.product_id = p_product_id
                       AND pli.minimum_quantity <= p_quantity
                       AND pl.is_active = 'Y'
                       AND p_as_of >= pl.valid_from
                       AND (pl.valid_to IS NULL OR p_as_of < pl.valid_to)
                       AND p_as_of >= pli.valid_from
                       AND (pli.valid_to IS NULL OR p_as_of < pli.valid_to)
                     ORDER BY pl.priority DESC,
                              pli.minimum_quantity DESC,
                              pli.price_list_item_id
              ) candidate
             WHERE ROWNUM = 1;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN NULL;
        END;

        IF p_coupon_code IS NOT NULL
           AND validate_coupon(
               p_coupon_code, p_customer_id, v_price * p_quantity, p_as_of
           ) = 1 THEN
            SELECT p.discount_type, p.discount_value
              INTO v_discount_type, v_discount_value
              FROM coupons c
              JOIN promotions p
                ON p.promotion_id = c.promotion_id
             WHERE UPPER(c.code) = UPPER(p_coupon_code);

            IF v_discount_type = 'PERCENTAGE' THEN
                v_price := v_price * (1 - v_discount_value / 100);
            ELSE
                v_price := GREATEST(0, v_price - v_discount_value);
            END IF;
        END IF;

        RETURN ROUND(v_price, 2);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20201, 'Active product was not found');
    END get_effective_price;
END pricing_pkg;
/
