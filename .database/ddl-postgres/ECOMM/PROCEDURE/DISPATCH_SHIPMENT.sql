CREATE PROCEDURE ecomm.dispatch_shipment(IN p_shipment_id bigint, IN p_shipped_at timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_shipped_at IS NULL
       OR p_shipped_at > clock_timestamp() + interval '5 minutes' THEN
        RAISE EXCEPTION 'Shipment dispatch time is invalid';
    END IF;

    SELECT shipment_status
      INTO v_status
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status <> 'READY' THEN
        RAISE EXCEPTION 'Only ready shipments can be dispatched';
    END IF;

    UPDATE ecomm.shipments
       SET shipment_status = 'SHIPPED',
           shipped_at = p_shipped_at,
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$procedure$;
