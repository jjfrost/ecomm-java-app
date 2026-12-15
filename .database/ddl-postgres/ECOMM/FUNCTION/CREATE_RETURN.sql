CREATE FUNCTION ecomm.create_return(p_order_id bigint, p_customer_id bigint, p_return_reason text, p_customer_notes text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_order_customer_id bigint;
    v_order_status character varying(20);
    v_return_reason character varying(40) := upper(btrim(p_return_reason));
    v_return_request_id bigint;
BEGIN
    IF v_return_reason IS NULL OR v_return_reason NOT IN (
        'DAMAGED',
        'DEFECTIVE',
        'WRONG_ITEM',
        'NOT_AS_DESCRIBED',
        'NO_LONGER_NEEDED',
        'OTHER'
    ) THEN
        RAISE EXCEPTION 'Unsupported return reason %', p_return_reason;
    END IF;

    SELECT customer_id, status
      INTO v_order_customer_id, v_order_status
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Order ID % does not belong to customer ID %',
            p_order_id, p_customer_id;
    END IF;
    IF v_order_status <> 'DELIVERED' THEN
        RAISE EXCEPTION 'Only delivered orders can be returned';
    END IF;

    v_return_request_id := nextval('ecomm.return_request_seq');
    INSERT INTO ecomm.return_requests (
        return_request_id,
        order_id,
        customer_id,
        return_reason,
        return_status,
        authorization_code,
        customer_notes,
        requested_at,
        authorized_at,
        received_at,
        completed_at
    )
    VALUES (
        v_return_request_id,
        p_order_id,
        p_customer_id,
        v_return_reason,
        'REQUESTED',
        NULL,
        NULLIF(btrim(p_customer_notes), ''),
        clock_timestamp(),
        NULL,
        NULL,
        NULL
    );

    RETURN v_return_request_id;
END;
$function$;
