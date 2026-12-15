CREATE PROCEDURE ecomm.assign_tracking(IN p_shipment_id bigint, IN p_tracking_number text, IN p_estimated_delivery_at timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
    v_existing_tracking_number character varying(100);
BEGIN
    IF p_tracking_number IS NULL OR btrim(p_tracking_number) = '' THEN
        RAISE EXCEPTION 'Tracking number is required';
    END IF;
    IF p_estimated_delivery_at IS NOT NULL
       AND p_estimated_delivery_at <= clock_timestamp() THEN
        RAISE EXCEPTION 'Estimated delivery time must be in the future';
    END IF;

    SELECT shipment_status, tracking_number
      INTO v_status, v_existing_tracking_number
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status NOT IN ('PENDING', 'READY') THEN
        RAISE EXCEPTION 'Tracking cannot be assigned in shipment state %', v_status;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.shipments
         WHERE tracking_number = btrim(p_tracking_number)
           AND shipment_id <> p_shipment_id
    ) THEN
        RAISE EXCEPTION 'Tracking number % is already assigned',
            p_tracking_number;
    END IF;

    UPDATE ecomm.shipments
       SET tracking_number = btrim(p_tracking_number),
           estimated_delivery_at = p_estimated_delivery_at,
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$procedure$;
