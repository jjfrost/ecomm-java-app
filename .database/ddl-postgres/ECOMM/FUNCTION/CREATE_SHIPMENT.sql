CREATE FUNCTION ecomm.create_shipment(p_order_id bigint, p_warehouse_id bigint, p_carrier_code text, p_service_level text, p_tracking_number text, p_estimated_delivery_at timestamp with time zone)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_order_status character varying(20);
    v_shipment_id bigint;
    v_tracking_number text := NULLIF(btrim(p_tracking_number), '');
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_carrier_code IS NULL OR btrim(p_carrier_code) = '' THEN
        RAISE EXCEPTION 'Shipment carrier code is required';
    END IF;
    IF p_service_level IS NULL OR btrim(p_service_level) = '' THEN
        RAISE EXCEPTION 'Shipment service level is required';
    END IF;
    IF p_estimated_delivery_at IS NOT NULL
       AND p_estimated_delivery_at <= v_now THEN
        RAISE EXCEPTION 'Estimated delivery time must be in the future';
    END IF;

    SELECT status
      INTO v_order_status
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_status NOT IN ('CONFIRMED', 'PROCESSING') THEN
        RAISE EXCEPTION 'Order ID % is not ready for fulfillment', p_order_id;
    END IF;

    PERFORM 1
      FROM ecomm.warehouses
     WHERE warehouse_id = p_warehouse_id
       AND status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active warehouse ID % was not found', p_warehouse_id;
    END IF;
    IF v_tracking_number IS NOT NULL
       AND EXISTS (
            SELECT 1
              FROM ecomm.shipments
             WHERE tracking_number = v_tracking_number
       ) THEN
        RAISE EXCEPTION 'Tracking number % is already assigned',
            v_tracking_number;
    END IF;

    v_shipment_id := nextval('ecomm.shipment_seq');
    INSERT INTO ecomm.shipments (
        shipment_id,
        order_id,
        warehouse_id,
        carrier_code,
        service_level,
        tracking_number,
        shipment_status,
        shipped_at,
        estimated_delivery_at,
        delivered_at,
        created_at,
        updated_at
    )
    VALUES (
        v_shipment_id,
        p_order_id,
        p_warehouse_id,
        btrim(p_carrier_code),
        btrim(p_service_level),
        v_tracking_number,
        'PENDING',
        NULL,
        p_estimated_delivery_at,
        NULL,
        v_now,
        v_now
    );

    RETURN v_shipment_id;
END;
$function$;
