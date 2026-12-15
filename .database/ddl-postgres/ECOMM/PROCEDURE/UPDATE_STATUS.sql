CREATE PROCEDURE ecomm.update_status(IN p_order_id bigint, IN p_new_status text, IN p_changed_by text, IN p_notes text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_previous_status character varying(20);
    v_new_status character varying(20) := upper(btrim(p_new_status));
    v_allowed boolean;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_changed_by IS NULL OR btrim(p_changed_by) = '' THEN
        RAISE EXCEPTION 'Order status actor is required';
    END IF;
    IF v_new_status IS NULL OR v_new_status NOT IN (
        'PENDING',
        'CONFIRMED',
        'PROCESSING',
        'SHIPPED',
        'DELIVERED',
        'CANCELLED'
    ) THEN
        RAISE EXCEPTION 'Unsupported order status %', p_new_status;
    END IF;

    SELECT status
      INTO v_previous_status
      FROM ecomm.orders
     WHERE order_id = p_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;

    v_allowed := CASE v_previous_status
        WHEN 'PENDING' THEN v_new_status IN ('CONFIRMED', 'CANCELLED')
        WHEN 'CONFIRMED' THEN v_new_status IN ('PROCESSING', 'CANCELLED')
        WHEN 'PROCESSING' THEN v_new_status IN ('SHIPPED', 'CANCELLED')
        WHEN 'SHIPPED' THEN v_new_status = 'DELIVERED'
        ELSE false
    END;
    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Order ID % cannot transition from % to %',
            p_order_id, v_previous_status, v_new_status;
    END IF;

    UPDATE ecomm.orders
       SET status = v_new_status,
           updated_at = v_now
     WHERE order_id = p_order_id;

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
        p_order_id,
        v_previous_status,
        v_new_status,
        v_now,
        btrim(p_changed_by),
        NULLIF(btrim(p_notes), '')
    );
END;
$procedure$;
