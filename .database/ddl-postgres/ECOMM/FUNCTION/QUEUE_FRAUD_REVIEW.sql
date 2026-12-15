CREATE FUNCTION ecomm.queue_fraud_review(p_payment_id bigint, p_order_id bigint, p_customer_id bigint, p_risk_score numeric, p_risk_reason text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_payment_order_id bigint;
    v_payment_customer_id bigint;
    v_payment_status character varying(30);
    v_review_id bigint;
BEGIN
    IF p_risk_score IS NULL OR p_risk_score < 0 OR p_risk_score > 100 THEN
        RAISE EXCEPTION 'Fraud risk score must be between zero and one hundred';
    END IF;
    IF p_risk_reason IS NULL OR btrim(p_risk_reason) = '' THEN
        RAISE EXCEPTION 'Fraud risk reason is required';
    END IF;

    SELECT order_id, customer_id, payment_status
      INTO v_payment_order_id, v_payment_customer_id, v_payment_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;
    IF v_payment_order_id <> p_order_id
       OR v_payment_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Payment ownership does not match the supplied order and customer';
    END IF;
    IF v_payment_status NOT IN ('PENDING', 'AUTHORIZED') THEN
        RAISE EXCEPTION 'Payment ID % cannot be queued for fraud review',
            p_payment_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.fraud_review_queue
         WHERE payment_id = p_payment_id
           AND review_status IN ('PENDING', 'IN_REVIEW')
    ) THEN
        RAISE EXCEPTION 'Payment ID % already has an open fraud review',
            p_payment_id;
    END IF;

    v_review_id := nextval('ecomm.fraud_review_seq');
    INSERT INTO ecomm.fraud_review_queue (
        fraud_review_id,
        payment_id,
        order_id,
        customer_id,
        risk_score,
        risk_reason,
        review_status,
        queued_at,
        reviewed_at,
        reviewed_by,
        review_notes
    )
    VALUES (
        v_review_id,
        p_payment_id,
        p_order_id,
        p_customer_id,
        p_risk_score,
        btrim(p_risk_reason),
        'PENDING',
        clock_timestamp(),
        NULL,
        NULL,
        NULL
    );

    RETURN v_review_id;
END;
$function$;
