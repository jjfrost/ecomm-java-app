CREATE PROCEDURE ecomm.release_stock(IN p_reservation_id bigint, IN p_reason text, IN p_performed_by text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_inventory_id bigint;
    v_order_id bigint;
    v_quantity numeric;
    v_status character varying(20);
    v_quantity_reserved numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Reservation release reason is required';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Reservation release actor is required';
    END IF;

    SELECT inventory_id, order_id, quantity, status
      INTO v_inventory_id, v_order_id, v_quantity, v_status
      FROM ecomm.inventory_reservations
     WHERE reservation_id = p_reservation_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reservation ID % was not found', p_reservation_id;
    END IF;
    IF v_status <> 'ACTIVE' THEN
        RAISE EXCEPTION 'Only active reservations can be released';
    END IF;

    SELECT quantity_reserved
      INTO v_quantity_reserved
      FROM ecomm.inventory
     WHERE inventory_id = v_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', v_inventory_id;
    END IF;
    IF v_quantity_reserved < v_quantity THEN
        RAISE EXCEPTION 'Reserved stock is inconsistent for inventory ID %',
            v_inventory_id;
    END IF;

    UPDATE ecomm.inventory_reservations
       SET status = 'RELEASED',
           released_at = v_now
     WHERE reservation_id = p_reservation_id;

    UPDATE ecomm.inventory
       SET quantity_reserved = quantity_reserved - v_quantity,
           last_updated = v_now
     WHERE inventory_id = v_inventory_id;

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
        v_inventory_id,
        'RELEASE',
        v_quantity,
        'ORDER',
        v_order_id,
        btrim(p_reason),
        btrim(p_performed_by),
        v_now
    );
END;
$procedure$;
