CREATE FUNCTION ecomm.request_refund(p_payment_id bigint, p_amount numeric, p_reason text, p_idempotency_key text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_payment_amount numeric;
    v_payment_status character varying(30);
    v_reserved_amount numeric;
    v_refund_id bigint;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Refund amount must be greater than zero';
    END IF;
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Refund reason is required';
    END IF;
    IF p_idempotency_key IS NULL OR btrim(p_idempotency_key) = '' THEN
        RAISE EXCEPTION 'Refund idempotency key is required';
    END IF;

    SELECT amount, payment_status
      INTO v_payment_amount, v_payment_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;
    IF v_payment_status NOT IN ('CAPTURED', 'SETTLED', 'PARTIALLY_REFUNDED') THEN
        RAISE EXCEPTION 'Payment ID % is not refundable', p_payment_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.refunds
         WHERE idempotency_key = btrim(p_idempotency_key)
    ) THEN
        RAISE EXCEPTION 'Refund idempotency key has already been used';
    END IF;

    SELECT COALESCE(sum(amount), 0)
      INTO v_reserved_amount
      FROM ecomm.refunds
     WHERE payment_id = p_payment_id
       AND refund_status IN ('PENDING', 'APPROVED', 'PROCESSING', 'COMPLETED');
    IF v_reserved_amount + p_amount > v_payment_amount THEN
        RAISE EXCEPTION 'Refunds would exceed payment amount for payment ID %',
            p_payment_id;
    END IF;

    v_refund_id := nextval('ecomm.refund_seq');
    INSERT INTO ecomm.refunds (
        refund_id,
        payment_id,
        amount,
        reason,
        refund_status,
        processor_refund_id,
        idempotency_key,
        requested_at,
        processed_at
    )
    VALUES (
        v_refund_id,
        p_payment_id,
        round(p_amount, 2),
        btrim(p_reason),
        'PENDING',
        NULL,
        btrim(p_idempotency_key),
        clock_timestamp(),
        NULL
    );

    RETURN v_refund_id;
END;
$function$;
