CREATE FUNCTION ecomm.reserve_stock(p_inventory_id bigint, p_order_id bigint, p_quantity numeric, p_expires_at timestamp with time zone, p_performed_by text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_quantity_on_hand numeric;
    v_quantity_reserved numeric;
    v_reservation_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Reservation quantity must be greater than zero';
    END IF;
    IF p_expires_at IS NULL OR p_expires_at <= v_now THEN
        RAISE EXCEPTION 'Reservation expiry must be in the future';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Reservation actor is required';
    END IF;

    PERFORM 1
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;

    SELECT quantity_on_hand, quantity_reserved
      INTO v_quantity_on_hand, v_quantity_reserved
      FROM ecomm.inventory
     WHERE inventory_id = p_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', p_inventory_id;
    END IF;
    IF p_quantity > v_quantity_on_hand - v_quantity_reserved THEN
        RAISE EXCEPTION 'Insufficient available stock for inventory ID %',
            p_inventory_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.inventory_reservations
         WHERE inventory_id = p_inventory_id
           AND order_id = p_order_id
           AND status = 'ACTIVE'
    ) THEN
        RAISE EXCEPTION 'An active reservation already exists for inventory ID % and order ID %',
            p_inventory_id, p_order_id;
    END IF;

    v_reservation_id := nextval('ecomm.inventory_reservation_seq');
    INSERT INTO ecomm.inventory_reservations (
        reservation_id,
        inventory_id,
        order_id,
        quantity,
        status,
        expires_at,
        created_at,
        released_at
    )
    VALUES (
        v_reservation_id,
        p_inventory_id,
        p_order_id,
        p_quantity,
        'ACTIVE',
        p_expires_at,
        v_now,
        NULL
    );

    UPDATE ecomm.inventory
       SET quantity_reserved = quantity_reserved + p_quantity,
           last_updated = v_now
     WHERE inventory_id = p_inventory_id;

    INSERT INTO ecomm.stock_movements (
        movement_id,
        inventory_id,
        movement_type,
        quantity,
        reference_type,
        reference_id,
        reason,
        performed_by,
        created_at
    )
    VALUES (
        nextval('ecomm.stock_movement_seq'),
        p_inventory_id,
        'RESERVATION',
        p_quantity,
        'ORDER',
        p_order_id,
        NULL,
        btrim(p_performed_by),
        v_now
    );

    RETURN v_reservation_id;
END;
$function$;
