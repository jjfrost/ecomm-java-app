CREATE FUNCTION ecomm.retry_payment(p_payment_id bigint, p_idempotency_key text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_payment_status character varying(30);
    v_attempt_count bigint;
    v_attempt_id bigint;
BEGIN
    IF p_idempotency_key IS NULL OR btrim(p_idempotency_key) = '' THEN
        RAISE EXCEPTION 'Payment retry idempotency key is required';
    END IF;

    SELECT payment_status
      INTO v_payment_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;
    IF v_payment_status <> 'FAILED' THEN
        RAISE EXCEPTION 'Only failed payments can be retried';
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.payment_attempts
         WHERE idempotency_key = btrim(p_idempotency_key)
    ) THEN
        RAISE EXCEPTION 'Payment retry idempotency key has already been used';
    END IF;

    SELECT count(*)
      INTO v_attempt_count
      FROM ecomm.payment_attempts
     WHERE payment_id = p_payment_id;
    IF v_attempt_count >= 5 THEN
        RAISE EXCEPTION 'Payment retry limit has been reached';
    END IF;

    v_attempt_id := nextval('ecomm.payment_attempt_seq');
    INSERT INTO ecomm.payment_attempts (
        payment_attempt_id,
        payment_id,
        attempt_number,
        idempotency_key,
        attempt_status,
        processor_transaction_id,
        failure_reason,
        attempted_at
    )
    VALUES (
        v_attempt_id,
        p_payment_id,
        v_attempt_count + 1,
        btrim(p_idempotency_key),
        'STARTED',
        NULL,
        NULL,
        clock_timestamp()
    );

    UPDATE ecomm.payments
       SET payment_status = 'PENDING',
           failure_reason = NULL
     WHERE payment_id = p_payment_id;

    RETURN v_attempt_id;
END;
$function$;
