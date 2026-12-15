CREATE FUNCTION ecomm.record_payment(p_order_id bigint, p_customer_id bigint, p_payment_method text, p_amount numeric, p_paid_at timestamp with time zone, p_confirmation text, p_processor_transaction_id text, p_payment_status text, p_failure_reason text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_payment_id bigint;
    v_order_customer_id bigint;
    v_payment_method character varying(30) := upper(btrim(p_payment_method));
    v_payment_status character varying(30) := upper(btrim(p_payment_status));
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Payment amount must be greater than zero';
    END IF;
    IF p_processor_transaction_id IS NULL
       OR btrim(p_processor_transaction_id) = '' THEN
        RAISE EXCEPTION 'Processor transaction identifier is required';
    END IF;
    IF v_payment_method IS NULL OR v_payment_method NOT IN (
        'CARD',
        'DIGITAL_WALLET',
        'BANK_TRANSFER',
        'GIFT_CARD',
        'CASH_ON_DELIVERY'
    ) THEN
        RAISE EXCEPTION 'Unsupported payment method %', p_payment_method;
    END IF;
    IF v_payment_status IS NULL OR v_payment_status NOT IN (
        'PENDING',
        'AUTHORIZED',
        'CAPTURED',
        'SETTLED',
        'FAILED'
    ) THEN
        RAISE EXCEPTION 'Unsupported initial payment status %', p_payment_status;
    END IF;
    IF v_payment_status = 'FAILED'
       AND (p_failure_reason IS NULL OR btrim(p_failure_reason) = '') THEN
        RAISE EXCEPTION 'Failed payments require a failure reason';
    END IF;
    IF v_payment_status <> 'FAILED'
       AND p_failure_reason IS NOT NULL
       AND btrim(p_failure_reason) <> '' THEN
        RAISE EXCEPTION 'Failure reason is only valid for failed payments';
    END IF;
    IF v_payment_status IN ('CAPTURED', 'SETTLED')
       AND p_paid_at IS NULL THEN
        RAISE EXCEPTION 'Captured or settled payments require a payment time';
    END IF;

    SELECT customer_id
      INTO v_order_customer_id
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Order ID % does not belong to customer ID %',
            p_order_id, p_customer_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.payments
         WHERE processor_transaction_id = btrim(p_processor_transaction_id)
    ) THEN
        RAISE EXCEPTION 'Processor transaction % has already been recorded',
            p_processor_transaction_id;
    END IF;

    v_payment_id := nextval('ecomm.payment_seq');
    INSERT INTO ecomm.payments (
        payment_id,
        order_id,
        customer_id,
        payment_method,
        amount,
        paid_at,
        confirmation,
        created_at,
        processor_transaction_id,
        payment_status,
        failure_reason
    )
    VALUES (
        v_payment_id,
        p_order_id,
        p_customer_id,
        v_payment_method,
        round(p_amount, 2),
        p_paid_at,
        NULLIF(btrim(p_confirmation), ''),
        v_now,
        btrim(p_processor_transaction_id),
        v_payment_status,
        CASE
            WHEN v_payment_status = 'FAILED' THEN btrim(p_failure_reason)
            ELSE NULL
        END
    );

    RETURN v_payment_id;
END;
$function$;
