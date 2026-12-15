CREATE PROCEDURE ecomm.set_item_disposition(IN p_return_request_id bigint, IN p_return_item_id bigint, IN p_disposition text, IN p_item_condition text, IN p_refund_amount numeric)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
    v_disposition character varying(30) := upper(btrim(p_disposition));
BEGIN
    IF v_disposition IS NULL OR v_disposition NOT IN (
        'RESTOCK',
        'REFURBISH',
        'RETURN_TO_VENDOR',
        'SCRAP',
        'REJECTED'
    ) THEN
        RAISE EXCEPTION 'Unsupported return disposition %', p_disposition;
    END IF;
    IF p_item_condition IS NULL OR btrim(p_item_condition) = '' THEN
        RAISE EXCEPTION 'Return item condition is required';
    END IF;
    IF v_disposition = 'REJECTED'
       AND p_refund_amount IS NOT NULL
       AND p_refund_amount > 0 THEN
        RAISE EXCEPTION 'Rejected return items cannot have a refund amount';
    END IF;
    IF v_disposition <> 'REJECTED' AND p_refund_amount IS NULL THEN
        RAISE EXCEPTION 'Accepted return items require a refund amount';
    END IF;
    IF p_refund_amount IS NOT NULL AND p_refund_amount < 0 THEN
        RAISE EXCEPTION 'Return item refund amount cannot be negative';
    END IF;

    SELECT return_status
      INTO v_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_status NOT IN ('RECEIVED', 'INSPECTED') THEN
        RAISE EXCEPTION 'Item disposition cannot be set in return state %',
            v_status;
    END IF;

    PERFORM 1
      FROM ecomm.return_items
     WHERE return_item_id = p_return_item_id
       AND return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return item ID % does not belong to return request ID %',
            p_return_item_id, p_return_request_id;
    END IF;

    UPDATE ecomm.return_items
       SET disposition = v_disposition,
           item_condition = btrim(p_item_condition),
           refund_amount = CASE
               WHEN v_disposition = 'REJECTED' THEN COALESCE(p_refund_amount, 0)
               ELSE round(p_refund_amount, 2)
           END
     WHERE return_item_id = p_return_item_id;

    UPDATE ecomm.return_requests
       SET return_status = 'INSPECTED'
     WHERE return_request_id = p_return_request_id;
END;
$procedure$;
