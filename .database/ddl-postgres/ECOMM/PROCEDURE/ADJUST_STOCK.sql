CREATE PROCEDURE ecomm.adjust_stock(IN p_inventory_id bigint, IN p_quantity_delta numeric, IN p_reason text, IN p_performed_by text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_quantity_on_hand numeric;
    v_quantity_reserved numeric;
    v_maximum_stock numeric;
    v_adjusted_quantity numeric;
    v_movement_type character varying(30);
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity_delta IS NULL OR p_quantity_delta = 0 THEN
        RAISE EXCEPTION 'Stock adjustment cannot be zero';
    END IF;
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Stock adjustment reason is required';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Stock adjustment actor is required';
    END IF;

    SELECT quantity_on_hand, quantity_reserved, maximum_stock
      INTO v_quantity_on_hand, v_quantity_reserved, v_maximum_stock
      FROM ecomm.inventory
     WHERE inventory_id = p_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', p_inventory_id;
    END IF;

    v_adjusted_quantity := v_quantity_on_hand + p_quantity_delta;
    IF v_adjusted_quantity < v_quantity_reserved THEN
        RAISE EXCEPTION 'Adjustment would reduce inventory below reserved stock';
    END IF;
    IF v_adjusted_quantity > v_maximum_stock THEN
        RAISE EXCEPTION 'Adjustment would exceed maximum stock';
    END IF;
    v_movement_type := CASE
        WHEN p_quantity_delta > 0 THEN 'ADJUSTMENT_INCREASE'
        ELSE 'ADJUSTMENT_DECREASE'
    END;

    UPDATE ecomm.inventory
       SET quantity_on_hand = v_adjusted_quantity,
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
        v_movement_type,
        abs(p_quantity_delta),
        'ADJUSTMENT',
        NULL,
        btrim(p_reason),
        btrim(p_performed_by),
        v_now
    );
END;
$procedure$;
