CREATE FUNCTION ecomm.get_effective_price(p_product_id bigint, p_quantity numeric, p_customer_id bigint, p_coupon_code text, p_as_of timestamp with time zone)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_as_of timestamp with time zone := COALESCE(p_as_of, clock_timestamp());
    v_coupon_code text := NULLIF(upper(btrim(p_coupon_code)), '');
    v_base_price numeric;
    v_subtotal numeric;
    v_promotion record;
    v_rule record;
    v_rule_matches boolean;
    v_all_rules_match boolean;
    v_numeric_value numeric;
    v_first_order boolean;
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Pricing quantity must be greater than zero';
    END IF;

    SELECT item.price
      INTO v_base_price
      FROM ecomm.price_list_items item
      JOIN ecomm.price_lists price_list
        ON price_list.price_list_id = item.price_list_id
     WHERE item.product_id = p_product_id
       AND item.minimum_quantity <= p_quantity
       AND item.valid_from <= v_as_of
       AND (item.valid_to IS NULL OR item.valid_to > v_as_of)
       AND price_list.is_active = 'Y'
       AND price_list.valid_from <= v_as_of
       AND (price_list.valid_to IS NULL OR price_list.valid_to > v_as_of)
     ORDER BY price_list.priority DESC,
              item.minimum_quantity DESC,
              item.price_list_item_id
     LIMIT 1;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No effective price was found for product ID %',
            p_product_id;
    END IF;

    v_subtotal := v_base_price * p_quantity;

    FOR v_promotion IN
        SELECT promotion.promotion_id,
               promotion.discount_type,
               promotion.discount_value,
               promotion.priority
          FROM ecomm.promotions promotion
         WHERE promotion.is_active = 'Y'
           AND promotion.valid_from <= v_as_of
           AND promotion.valid_to > v_as_of
           AND (
                promotion.usage_limit IS NULL
                OR promotion.usage_count < promotion.usage_limit
           )
           AND (
                (
                    v_coupon_code IS NULL
                    AND NOT EXISTS (
                        SELECT 1
                          FROM ecomm.coupons coupon
                         WHERE coupon.promotion_id = promotion.promotion_id
                    )
                )
                OR (
                    v_coupon_code IS NOT NULL
                    AND EXISTS (
                        SELECT 1
                          FROM ecomm.coupons coupon
                         WHERE coupon.promotion_id = promotion.promotion_id
                           AND upper(coupon.code) = v_coupon_code
                           AND coupon.is_active = 'Y'
                           AND coupon.valid_from <= v_as_of
                           AND coupon.valid_to > v_as_of
                           AND (
                                coupon.usage_limit IS NULL
                                OR coupon.usage_count < coupon.usage_limit
                           )
                    )
                )
           )
         ORDER BY promotion.priority DESC, promotion.promotion_id
    LOOP
        v_all_rules_match := true;

        FOR v_rule IN
            SELECT rule_type, rule_operator, rule_value
              FROM ecomm.promotion_rules
             WHERE promotion_id = v_promotion.promotion_id
             ORDER BY promotion_rule_id
        LOOP
            v_rule_matches := false;

            IF v_rule.rule_type IN ('MINIMUM_SUBTOTAL', 'MINIMUM_QUANTITY') THEN
                IF btrim(v_rule.rule_value)
                   ~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$' THEN
                    v_numeric_value := btrim(v_rule.rule_value)::numeric;
                    v_rule_matches := CASE v_rule.rule_operator
                        WHEN 'EQUALS' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal = v_numeric_value
                                ELSE p_quantity = v_numeric_value
                            END
                        WHEN 'NOT_EQUALS' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal <> v_numeric_value
                                ELSE p_quantity <> v_numeric_value
                            END
                        WHEN 'GREATER_THAN' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal > v_numeric_value
                                ELSE p_quantity > v_numeric_value
                            END
                        WHEN 'GREATER_THAN_OR_EQUAL' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal >= v_numeric_value
                                ELSE p_quantity >= v_numeric_value
                            END
                        WHEN 'LESS_THAN' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal < v_numeric_value
                                ELSE p_quantity < v_numeric_value
                            END
                        WHEN 'IN' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN
                                    v_subtotal::text = ANY (
                                        regexp_split_to_array(
                                            regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g'),
                                            ','
                                        )
                                    )
                                ELSE
                                    p_quantity::text = ANY (
                                        regexp_split_to_array(
                                            regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g'),
                                            ','
                                        )
                                    )
                            END
                        ELSE false
                    END;
                END IF;
            ELSIF v_rule.rule_type = 'PRODUCT' THEN
                v_rule_matches := CASE v_rule.rule_operator
                    WHEN 'EQUALS' THEN p_product_id::text = btrim(v_rule.rule_value)
                    WHEN 'NOT_EQUALS' THEN p_product_id::text <> btrim(v_rule.rule_value)
                    WHEN 'IN' THEN
                        p_product_id::text = ANY (
                            regexp_split_to_array(
                                regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g'),
                                ','
                            )
                        )
                    ELSE false
                END;
            ELSIF v_rule.rule_type = 'FIRST_ORDER' THEN
                v_first_order := p_customer_id IS NOT NULL
                    AND NOT EXISTS (
                        SELECT 1
                          FROM ecomm.orders
                         WHERE customer_id = p_customer_id
                    );
                v_rule_matches := CASE v_rule.rule_operator
                    WHEN 'EQUALS' THEN
                        v_first_order = (
                            upper(btrim(v_rule.rule_value)) IN ('Y', 'YES', 'TRUE', '1')
                        )
                    WHEN 'NOT_EQUALS' THEN
                        v_first_order <> (
                            upper(btrim(v_rule.rule_value)) IN ('Y', 'YES', 'TRUE', '1')
                        )
                    ELSE false
                END;
            END IF;

            IF NOT v_rule_matches THEN
                v_all_rules_match := false;
                EXIT;
            END IF;
        END LOOP;

        IF v_all_rules_match THEN
            IF v_promotion.discount_type = 'PERCENTAGE' THEN
                RETURN round(
                    greatest(
                        0,
                        v_base_price
                            - (v_base_price * v_promotion.discount_value / 100)
                    ),
                    2
                );
            END IF;

            RETURN round(
                greatest(0, v_base_price - v_promotion.discount_value),
                2
            );
        END IF;
    END LOOP;

    RETURN round(v_base_price, 2);
END;
$function$;
