CREATE PROCEDURE ecomm.update_refund_status(IN p_refund_id bigint, IN p_status text, IN p_processor_refund_id text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_payment_id bigint;
    v_payment_amount numeric;
    v_previous_status character varying(30);
    v_status character varying(30) := upper(btrim(p_status));
    v_allowed boolean;
    v_completed_amount numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_status IS NULL OR v_status NOT IN (
        'PENDING',
        'APPROVED',
        'PROCESSING',
        'COMPLETED',
        'REJECTED',
        'FAILED',
        'CANCELLED'
    ) THEN
        RAISE EXCEPTION 'Unsupported refund status %', p_status;
    END IF;

    SELECT payment_id
      INTO v_payment_id
      FROM ecomm.refunds
     WHERE refund_id = p_refund_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Refund ID % was not found', p_refund_id;
    END IF;

    SELECT amount
      INTO v_payment_amount
      FROM ecomm.payments
     WHERE payment_id = v_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', v_payment_id;
    END IF;

    SELECT refund_status
      INTO v_previous_status
      FROM ecomm.refunds
     WHERE refund_id = p_refund_id
     FOR UPDATE;

    v_allowed := CASE v_previous_status
        WHEN 'PENDING' THEN
            v_status IN ('APPROVED', 'REJECTED', 'FAILED', 'CANCELLED')
        WHEN 'APPROVED' THEN
            v_status IN ('PROCESSING', 'REJECTED', 'FAILED', 'CANCELLED')
        WHEN 'PROCESSING' THEN v_status IN ('COMPLETED', 'FAILED')
        ELSE false
    END;
    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Refund ID % cannot transition from % to %',
            p_refund_id, v_previous_status, v_status;
    END IF;
    IF v_status = 'COMPLETED'
       AND (
            p_processor_refund_id IS NULL
            OR btrim(p_processor_refund_id) = ''
       ) THEN
        RAISE EXCEPTION 'Completed refunds require a processor refund identifier';
    END IF;

    UPDATE ecomm.refunds
       SET refund_status = v_status,
           processor_refund_id = COALESCE(
               NULLIF(btrim(p_processor_refund_id), ''),
               processor_refund_id
           ),
           processed_at = CASE
               WHEN v_status IN ('COMPLETED', 'REJECTED', 'FAILED', 'CANCELLED')
                   THEN v_now
               ELSE processed_at
           END
     WHERE refund_id = p_refund_id;

    IF v_status = 'COMPLETED' THEN
        SELECT COALESCE(sum(amount), 0)
          INTO v_completed_amount
          FROM ecomm.refunds
         WHERE payment_id = v_payment_id
           AND refund_status = 'COMPLETED';

        UPDATE ecomm.payments
           SET payment_status = CASE
               WHEN v_completed_amount >= v_payment_amount THEN 'REFUNDED'
               ELSE 'PARTIALLY_REFUNDED'
           END
         WHERE payment_id = v_payment_id;
    END IF;
END;
$procedure$;
