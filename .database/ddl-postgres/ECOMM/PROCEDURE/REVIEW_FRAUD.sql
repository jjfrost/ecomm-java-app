CREATE PROCEDURE ecomm.review_fraud(IN p_fraud_review_id bigint, IN p_decision text, IN p_reviewer text, IN p_notes text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_payment_id bigint;
    v_review_status character varying(30);
    v_decision text := upper(btrim(p_decision));
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_decision IS NULL OR v_decision NOT IN ('APPROVE', 'REJECT') THEN
        RAISE EXCEPTION 'Unsupported fraud decision %', p_decision;
    END IF;
    IF p_reviewer IS NULL OR btrim(p_reviewer) = '' THEN
        RAISE EXCEPTION 'Fraud reviewer is required';
    END IF;
    IF p_notes IS NULL OR btrim(p_notes) = '' THEN
        RAISE EXCEPTION 'Fraud review notes are required';
    END IF;

    SELECT payment_id, review_status
      INTO v_payment_id, v_review_status
      FROM ecomm.fraud_review_queue
     WHERE fraud_review_id = p_fraud_review_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Fraud review ID % was not found', p_fraud_review_id;
    END IF;
    IF v_review_status NOT IN ('PENDING', 'IN_REVIEW') THEN
        RAISE EXCEPTION 'Fraud review ID % is already closed', p_fraud_review_id;
    END IF;

    UPDATE ecomm.fraud_review_queue
       SET review_status = CASE
               WHEN v_decision = 'APPROVE' THEN 'APPROVED'
               ELSE 'REJECTED'
           END,
           reviewed_at = v_now,
           reviewed_by = btrim(p_reviewer),
           review_notes = btrim(p_notes)
     WHERE fraud_review_id = p_fraud_review_id;

    IF v_decision = 'REJECT' THEN
        UPDATE ecomm.payments
           SET payment_status = 'FAILED',
               failure_reason = 'Rejected by fraud review'
         WHERE payment_id = v_payment_id
           AND payment_status IN ('PENDING', 'AUTHORIZED');
    END IF;
END;
$procedure$;
