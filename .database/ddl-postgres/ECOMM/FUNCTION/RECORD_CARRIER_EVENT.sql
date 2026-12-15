CREATE FUNCTION ecomm.record_carrier_event(p_shipment_id bigint, p_event_code text, p_event_description text, p_event_location text, p_event_time timestamp with time zone)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_status character varying(30);
    v_tracking_number character varying(100);
    v_latest_event_time timestamp with time zone;
    v_event_code character varying(40) := upper(btrim(p_event_code));
    v_event_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_event_code IS NULL OR v_event_code NOT IN (
        'LABEL_CREATED',
        'PICKED_UP',
        'IN_TRANSIT',
        'OUT_FOR_DELIVERY',
        'DELIVERED',
        'DELIVERY_EXCEPTION',
        'RETURNED_TO_SENDER'
    ) THEN
        RAISE EXCEPTION 'Unsupported carrier event %', p_event_code;
    END IF;
    IF p_event_description IS NULL OR btrim(p_event_description) = '' THEN
        RAISE EXCEPTION 'Carrier event description is required';
    END IF;
    IF p_event_time IS NULL OR p_event_time > v_now + interval '5 minutes' THEN
        RAISE EXCEPTION 'Carrier event time is invalid';
    END IF;

    SELECT shipment_status, tracking_number
      INTO v_status, v_tracking_number
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status IN ('DELIVERED', 'CANCELLED') THEN
        RAISE EXCEPTION 'Carrier events cannot be added to a terminal shipment';
    END IF;
    IF v_tracking_number IS NULL OR btrim(v_tracking_number) = '' THEN
        RAISE EXCEPTION 'Carrier events require a tracking number';
    END IF;
    IF v_event_code <> 'LABEL_CREATED'
       AND v_status NOT IN ('SHIPPED', 'IN_TRANSIT', 'EXCEPTION') THEN
        RAISE EXCEPTION 'Movement events require a dispatched shipment';
    END IF;

    SELECT max(event_time)
      INTO v_latest_event_time
      FROM ecomm.carrier_events
     WHERE shipment_id = p_shipment_id;
    IF v_latest_event_time IS NOT NULL
       AND p_event_time < v_latest_event_time THEN
        RAISE EXCEPTION 'Carrier event time precedes the latest event';
    END IF;

    v_event_id := nextval('ecomm.carrier_event_seq');
    INSERT INTO ecomm.carrier_events (
        carrier_event_id,
        shipment_id,
        event_code,
        event_description,
        event_location,
        event_time,
        received_at
    )
    VALUES (
        v_event_id,
        p_shipment_id,
        v_event_code,
        btrim(p_event_description),
        NULLIF(btrim(p_event_location), ''),
        p_event_time,
        v_now
    );

    UPDATE ecomm.shipments
       SET shipment_status = CASE v_event_code
               WHEN 'PICKED_UP' THEN 'IN_TRANSIT'
               WHEN 'IN_TRANSIT' THEN 'IN_TRANSIT'
               WHEN 'OUT_FOR_DELIVERY' THEN 'IN_TRANSIT'
               WHEN 'DELIVERED' THEN 'DELIVERED'
               WHEN 'DELIVERY_EXCEPTION' THEN 'EXCEPTION'
               WHEN 'RETURNED_TO_SENDER' THEN 'EXCEPTION'
               ELSE shipment_status
           END,
           delivered_at = CASE
               WHEN v_event_code = 'DELIVERED' THEN p_event_time
               ELSE delivered_at
           END,
           updated_at = v_now
     WHERE shipment_id = p_shipment_id;

    RETURN v_event_id;
END;
$function$;
