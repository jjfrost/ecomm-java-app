CREATE PROCEDURE ecomm.cancel_order(IN p_order_id bigint, IN p_reason text, IN p_changed_by text)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Order cancellation reason is required';
    END IF;

    CALL ecomm.update_status(
        p_order_id,
        'CANCELLED',
        p_changed_by,
        p_reason
    );
END;
$procedure$;
