CREATE FUNCTION ecomm.submit_order(p_customer_id bigint, p_cart_id bigint, p_total_amount numeric, p_requested_by text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_cart_customer_id bigint;
    v_cart_status character varying(20);
    v_cart_expires_at timestamp with time zone;
    v_cart_total numeric;
    v_order_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_total_amount IS NULL OR p_total_amount < 0 THEN
        RAISE EXCEPTION 'Order total must be nonnegative';
    END IF;
    IF p_requested_by IS NULL OR btrim(p_requested_by) = '' THEN
        RAISE EXCEPTION 'Order requester is required';
    END IF;

    PERFORM 1
      FROM ecomm.customers
     WHERE customer_id = p_customer_id
       AND is_active = 'Y';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active customer ID % was not found', p_customer_id;
    END IF;

    SELECT customer_id, status, expires_at
      INTO v_cart_customer_id, v_cart_status, v_cart_expires_at
      FROM ecomm.shopping_carts
     WHERE cart_id = p_cart_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Cart ID % was not found', p_cart_id;
    END IF;
    IF v_cart_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Cart ID % does not belong to customer ID %',
            p_cart_id, p_customer_id;
    END IF;
    IF v_cart_status <> 'ACTIVE' OR v_cart_expires_at <= v_now THEN
        RAISE EXCEPTION 'Cart ID % is not active', p_cart_id;
    END IF;

    SELECT COALESCE(
               sum((unit_price - unit_discount) * quantity),
               0
           )
      INTO v_cart_total
      FROM ecomm.cart_items
     WHERE cart_id = p_cart_id;
    IF v_cart_total <= 0 THEN
        RAISE EXCEPTION 'Cart ID % contains no billable items', p_cart_id;
    END IF;
    IF round(v_cart_total, 2) <> round(p_total_amount, 2) THEN
        RAISE EXCEPTION 'Cart total % does not match submitted total %',
            v_cart_total, p_total_amount;
    END IF;

    v_order_id := nextval('ecomm.order_seq');
    INSERT INTO ecomm.orders (
        order_id,
        customer_id,
        order_date,
        status,
        total_amount,
        created_at,
        updated_at
    )
    VALUES (
        v_order_id,
        p_customer_id,
        v_now,
        'PENDING',
        round(p_total_amount, 2),
        v_now,
        v_now
    );

    INSERT INTO ecomm.order_status_history (
        history_id,
        order_id,
        previous_status,
        new_status,
        changed_at,
        changed_by,
        notes
    )
    VALUES (
        nextval('ecomm.order_status_history_seq'),
        v_order_id,
        NULL,
        'PENDING',
        v_now,
        btrim(p_requested_by),
        'Order submitted'
    );

    RETURN v_order_id;
END;
$function$;
