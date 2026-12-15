CREATE FUNCTION ecomm.create_purchase_order(p_supplier_id bigint, p_warehouse_id bigint, p_expected_date date, p_tax_amount numeric, p_shipping_amount numeric, p_created_by text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_purchase_order_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_expected_date IS NULL OR p_expected_date < current_date THEN
        RAISE EXCEPTION 'Expected delivery date cannot be in the past';
    END IF;
    IF p_tax_amount IS NULL OR p_tax_amount < 0 THEN
        RAISE EXCEPTION 'Purchase order tax amount must be nonnegative';
    END IF;
    IF p_shipping_amount IS NULL OR p_shipping_amount < 0 THEN
        RAISE EXCEPTION 'Purchase order shipping amount must be nonnegative';
    END IF;
    IF p_created_by IS NULL OR btrim(p_created_by) = '' THEN
        RAISE EXCEPTION 'Purchase order creator is required';
    END IF;

    PERFORM 1
      FROM ecomm.suppliers
     WHERE supplier_id = p_supplier_id
       AND supplier_status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active supplier ID % was not found', p_supplier_id;
    END IF;

    PERFORM 1
      FROM ecomm.warehouses
     WHERE warehouse_id = p_warehouse_id
       AND status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active warehouse ID % was not found', p_warehouse_id;
    END IF;

    v_purchase_order_id := nextval('ecomm.purchase_order_seq');
    INSERT INTO ecomm.purchase_orders (
        purchase_order_id,
        po_number,
        supplier_id,
        warehouse_id,
        purchase_order_status,
        order_date,
        expected_date,
        subtotal,
        tax_amount,
        shipping_amount,
        total_amount,
        created_by,
        approved_by,
        approved_at,
        created_at,
        updated_at
    )
    VALUES (
        v_purchase_order_id,
        'PO-' || to_char(current_date, 'YYYYMMDD')
            || '-' || lpad(v_purchase_order_id::text, 10, '0'),
        p_supplier_id,
        p_warehouse_id,
        'DRAFT',
        current_date,
        p_expected_date,
        0,
        round(p_tax_amount, 2),
        round(p_shipping_amount, 2),
        round(p_tax_amount + p_shipping_amount, 2),
        btrim(p_created_by),
        NULL,
        NULL,
        v_now,
        v_now
    );

    RETURN v_purchase_order_id;
END;
$function$;
