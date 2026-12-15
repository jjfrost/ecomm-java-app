CREATE PROCEDURE ecomm.receive_stock(IN p_inventory_id bigint, IN p_quantity numeric, IN p_reference text, IN p_performed_by text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_quantity_on_hand numeric;
    v_maximum_stock numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Receipt quantity must be greater than zero';
    END IF;
    IF p_reference IS NULL OR btrim(p_reference) = '' THEN
        RAISE EXCEPTION 'Receipt reference is required';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Receipt actor is required';
    END IF;

    SELECT quantity_on_hand, maximum_stock
      INTO v_quantity_on_hand, v_maximum_stock
      FROM ecomm.inventory
     WHERE inventory_id = p_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', p_inventory_id;
    END IF;
    IF v_quantity_on_hand + p_quantity > v_maximum_stock THEN
        RAISE EXCEPTION 'Receipt would exceed maximum stock for inventory ID %',
            p_inventory_id;
    END IF;

    UPDATE ecomm.inventory
       SET quantity_on_hand = quantity_on_hand + p_quantity,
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
        'RECEIPT',
        p_quantity,
        'RECEIPT',
        NULL,
        btrim(p_reference),
        btrim(p_performed_by),
        v_now
    );
END;
$procedure$;
