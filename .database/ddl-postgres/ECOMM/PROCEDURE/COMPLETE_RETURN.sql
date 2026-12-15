CREATE PROCEDURE ecomm.complete_return(IN p_return_request_id bigint)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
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
        RAISE EXCEPTION 'Return cannot be completed in state %', v_status;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.return_items
         WHERE return_request_id = p_return_request_id
           AND disposition = 'PENDING'
    ) THEN
        RAISE EXCEPTION 'Every return item requires a disposition';
    END IF;
    IF NOT EXISTS (
        SELECT 1
          FROM ecomm.return_items
         WHERE return_request_id = p_return_request_id
    ) THEN
        RAISE EXCEPTION 'Return request requires at least one item';
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = 'COMPLETED',
           completed_at = clock_timestamp()
     WHERE return_request_id = p_return_request_id;
END;
$procedure$;
