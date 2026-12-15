CREATE PROCEDURE ecomm.update_payment_status(IN p_payment_id bigint, IN p_status text, IN p_confirmation text, IN p_failure_reason text, IN p_paid_at timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_previous_status character varying(30);
    v_status character varying(30) := upper(btrim(p_status));
    v_allowed boolean;
BEGIN
    IF v_status IS NULL OR v_status NOT IN (
        'PENDING',
        'AUTHORIZED',
        'CAPTURED',
        'SETTLED',
        'FAILED',
        'VOIDED',
        'PARTIALLY_REFUNDED',
        'REFUNDED'
    ) THEN
        RAISE EXCEPTION 'Unsupported payment status %', p_status;
    END IF;

    SELECT payment_status
      INTO v_previous_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;

    v_allowed := CASE v_previous_status
        WHEN 'PENDING' THEN v_status IN ('AUTHORIZED', 'FAILED', 'VOIDED')
        WHEN 'AUTHORIZED' THEN v_status IN ('CAPTURED', 'FAILED', 'VOIDED')
        WHEN 'CAPTURED' THEN
            v_status IN ('SETTLED', 'PARTIALLY_REFUNDED', 'REFUNDED')
        WHEN 'SETTLED' THEN v_status IN ('PARTIALLY_REFUNDED', 'REFUNDED')
        WHEN 'FAILED' THEN v_status IN ('PENDING', 'AUTHORIZED')
        WHEN 'PARTIALLY_REFUNDED' THEN v_status = 'REFUNDED'
        ELSE false
    END;
    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Payment ID % cannot transition from % to %',
            p_payment_id, v_previous_status, v_status;
    END IF;
    IF v_status = 'FAILED'
       AND (p_failure_reason IS NULL OR btrim(p_failure_reason) = '') THEN
        RAISE EXCEPTION 'Failed payments require a failure reason';
    END IF;
    IF v_status IN ('CAPTURED', 'SETTLED') AND p_paid_at IS NULL THEN
        RAISE EXCEPTION 'Captured or settled payments require a payment time';
    END IF;

    UPDATE ecomm.payments
       SET payment_status = v_status,
           confirmation = COALESCE(NULLIF(btrim(p_confirmation), ''), confirmation),
           failure_reason = CASE
               WHEN v_status = 'FAILED' THEN btrim(p_failure_reason)
               ELSE NULL
           END,
           paid_at = COALESCE(p_paid_at, paid_at)
     WHERE payment_id = p_payment_id;
END;
$procedure$;
