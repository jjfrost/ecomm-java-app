CREATE PROCEDURE ecomm.cancel_return(IN p_return_request_id bigint, IN p_reason text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Return cancellation reason is required';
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
    IF v_status NOT IN ('REQUESTED', 'AUTHORIZED') THEN
        RAISE EXCEPTION 'Return cannot be cancelled in state %', v_status;
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = 'CANCELLED',
           completed_at = clock_timestamp()
     WHERE return_request_id = p_return_request_id;
END;
$procedure$;
