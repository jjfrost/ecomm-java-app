CREATE PROCEDURE ecomm.authorize_return(IN p_return_request_id bigint, IN p_approved text, IN p_reviewed_by text, IN p_review_notes text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
    v_approved text := upper(btrim(p_approved));
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_approved IS NULL OR v_approved NOT IN ('Y', 'N') THEN
        RAISE EXCEPTION 'Return approval flag must be Y or N';
    END IF;
    IF p_reviewed_by IS NULL OR btrim(p_reviewed_by) = '' THEN
        RAISE EXCEPTION 'Return reviewer is required';
    END IF;
    IF p_review_notes IS NULL OR btrim(p_review_notes) = '' THEN
        RAISE EXCEPTION 'Return review notes are required';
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
    IF v_status <> 'REQUESTED' THEN
        RAISE EXCEPTION 'Only requested returns can be authorized';
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = CASE
               WHEN v_approved = 'Y' THEN 'AUTHORIZED'
               ELSE 'REJECTED'
           END,
           authorization_code = CASE
               WHEN v_approved = 'Y'
                   THEN 'RMA-' || lpad(p_return_request_id::text, 12, '0')
               ELSE NULL
           END,
           authorized_at = CASE
               WHEN v_approved = 'Y' THEN v_now
               ELSE NULL
           END,
           completed_at = CASE
               WHEN v_approved = 'N' THEN v_now
               ELSE NULL
           END
     WHERE return_request_id = p_return_request_id;
END;
$procedure$;
