CREATE PROCEDURE ecomm.ready_shipment(IN p_shipment_id bigint)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
    v_tracking_number character varying(100);
BEGIN
    SELECT shipment_status, tracking_number
      INTO v_status, v_tracking_number
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status <> 'PENDING' THEN
        RAISE EXCEPTION 'Only pending shipments can be marked ready';
    END IF;
    IF v_tracking_number IS NULL OR btrim(v_tracking_number) = '' THEN
        RAISE EXCEPTION 'Shipment requires a tracking number';
    END IF;
    IF NOT EXISTS (
        SELECT 1
          FROM ecomm.shipment_items
         WHERE shipment_id = p_shipment_id
    ) THEN
        RAISE EXCEPTION 'Shipment requires at least one item';
    END IF;

    UPDATE ecomm.shipments
       SET shipment_status = 'READY',
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$procedure$;
