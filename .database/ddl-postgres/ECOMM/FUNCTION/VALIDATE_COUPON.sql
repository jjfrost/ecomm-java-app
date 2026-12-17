CREATE FUNCTION ecomm.validate_coupon(p_coupon_code text, p_customer_id bigint, p_subtotal numeric, p_as_of timestamp with time zone)
 RETURNS integer
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    -- Oracle treats an empty or blank code as NULL.
    v_code text := NULLIF(upper(btrim(p_coupon_code)), '');
    v_as_of timestamp with time zone := COALESCE(p_as_of, statement_timestamp());
    v_customer_count bigint;
    v_order_count bigint;
    v_customer_uses bigint;
    v_number numeric;
    v_rule_matches boolean;
    v_all_rules_match boolean;
    v_expected_first_order boolean;
    v_coupon record;
    v_rule record;
BEGIN
    IF v_code IS NULL OR p_subtotal IS NULL OR p_subtotal < 0 OR p_customer_id IS NULL THEN
        RETURN 0;
    END IF;

    SELECT count(*)
      INTO v_customer_count
      FROM ecomm.customers
     WHERE customer_id = p_customer_id
       AND is_active = 'Y';
    IF v_customer_count = 0 THEN
        RETURN 0;
    END IF;

    SELECT count(*)
      INTO v_order_count
      FROM ecomm.orders
     WHERE customer_id = p_customer_id;

    FOR v_coupon IN
        SELECT coupon.coupon_id, coupon.promotion_id, coupon.per_customer_limit
          FROM ecomm.coupons coupon
          JOIN ecomm.promotions promotion
            ON promotion.promotion_id = coupon.promotion_id
         WHERE upper(coupon.code) = v_code
           AND coupon.is_active = 'Y'
           AND promotion.is_active = 'Y'
           AND coupon.valid_from <= v_as_of
           AND coupon.valid_to > v_as_of
           AND promotion.valid_from <= v_as_of
           AND promotion.valid_to > v_as_of
           AND (coupon.usage_limit IS NULL OR coupon.usage_count < coupon.usage_limit)
           AND (promotion.usage_limit IS NULL OR promotion.usage_count < promotion.usage_limit)
         ORDER BY promotion.priority DESC, promotion.promotion_id, coupon.coupon_id
    LOOP
        v_all_rules_match := true;
        IF v_coupon.per_customer_limit IS NOT NULL THEN
            -- CHECKED_OUT carts are the only available per-customer coupon-use evidence.
            SELECT count(*)
              INTO v_customer_uses
              FROM ecomm.shopping_carts
             WHERE customer_id = p_customer_id
               AND status = 'CHECKED_OUT'
               AND upper(coupon_code) = v_code;
            IF v_customer_uses >= v_coupon.per_customer_limit THEN
                v_all_rules_match := false;
            END IF;
        END IF;

        IF v_all_rules_match THEN
            FOR v_rule IN
                SELECT rule_type, rule_operator, rule_value
                  FROM ecomm.promotion_rules
                 WHERE promotion_id = v_coupon.promotion_id
                 ORDER BY promotion_rule_id
            LOOP
                v_rule_matches := false;
                IF v_rule.rule_type = 'MINIMUM_SUBTOTAL' THEN
                    IF btrim(v_rule.rule_value) ~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$' THEN
                        -- Equivalent to the Oracle DECIMAL_NUMBER helper for values accepted by the pattern.
                        v_number := CAST(btrim(v_rule.rule_value) AS numeric);
                        v_rule_matches := CASE v_rule.rule_operator
                            WHEN 'EQUALS' THEN p_subtotal = v_number
                            WHEN 'NOT_EQUALS' THEN p_subtotal <> v_number
                            WHEN 'GREATER_THAN' THEN p_subtotal > v_number
                            WHEN 'GREATER_THAN_OR_EQUAL' THEN p_subtotal >= v_number
                            WHEN 'LESS_THAN' THEN p_subtotal < v_number
                            -- TO_CHAR(p_subtotal, 'TM9') renders the minimal form without a leading zero.
                            WHEN 'IN' THEN strpos(
                                ',' || regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g') || ',',
                                ',' || regexp_replace(CAST(trim_scale(p_subtotal) AS text), '^(-?)0[.]', '\1.') || ','
                            ) > 0
                            ELSE false
                        END;
                    END IF;
                ELSIF v_rule.rule_type = 'FIRST_ORDER' THEN
                    v_expected_first_order := upper(btrim(v_rule.rule_value)) IN ('Y', 'YES', 'TRUE', '1');
                    v_rule_matches := CASE v_rule.rule_operator
                        WHEN 'EQUALS' THEN (v_order_count = 0) = v_expected_first_order
                        WHEN 'NOT_EQUALS' THEN (v_order_count = 0) <> v_expected_first_order
                        ELSE false
                    END;
                END IF;

                -- Product, quantity, and segment rules lack provable context in this signature.
                IF v_rule_matches IS NULL OR NOT v_rule_matches THEN
                    v_all_rules_match := false;
                    EXIT;
                END IF;
            END LOOP;
        END IF;

        IF v_all_rules_match THEN
            RETURN 1;
        END IF;
    END LOOP;
    RETURN 0;
EXCEPTION
    -- Oracle VALUE_ERROR, INVALID_NUMBER, and ORA-01426 numeric overflow return 0.
    WHEN invalid_text_representation OR numeric_value_out_of_range OR string_data_right_truncation THEN
        RETURN 0;
END;
$function$;
