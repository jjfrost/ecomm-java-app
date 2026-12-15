CREATE PROCEDURE ecomm.receive_return(IN p_return_request_id bigint, IN p_received_at timestamp with time zone, IN p_received_by text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_received_at IS NULL OR p_received_at > clock_timestamp() THEN
        RAISE EXCEPTION 'Return receipt time cannot be in the future';
    END IF;
    IF p_received_by IS NULL OR btrim(p_received_by) = '' THEN
        RAISE EXCEPTION 'Return receipt actor is required';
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
    IF v_status NOT IN ('AUTHORIZED', 'IN_TRANSIT') THEN
        RAISE EXCEPTION 'Return cannot be received in state %', v_status;
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = 'RECEIVED',
           received_at = p_received_at
     WHERE return_request_id = p_return_request_id;
END;
$procedure$;
