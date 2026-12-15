CREATE PROCEDURE ecomm.cancel_shipment(IN p_shipment_id bigint, IN p_reason text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Shipment cancellation reason is required';
    END IF;

    SELECT shipment_status
      INTO v_status
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status NOT IN ('PENDING', 'READY') THEN
        RAISE EXCEPTION 'Shipment cannot be cancelled in state %', v_status;
    END IF;

    UPDATE ecomm.shipments
       SET shipment_status = 'CANCELLED',
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$procedure$;
