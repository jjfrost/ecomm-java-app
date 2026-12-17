CREATE OR REPLACE PACKAGE BODY ECOMM.payment_pkg AS
    FUNCTION record_payment(
        p_order_id IN NUMBER,
        p_customer_id IN NUMBER,
        p_payment_method IN VARCHAR2,
        p_amount IN NUMBER,
        p_paid_at IN TIMESTAMP,
        p_confirmation IN VARCHAR2,
        p_processor_transaction_id IN VARCHAR2,
        p_payment_status IN VARCHAR2,
        p_failure_reason IN VARCHAR2
    ) RETURN NUMBER IS
        v_payment_id NUMBER := payment_seq.NEXTVAL;
    BEGIN
        IF p_amount IS NULL OR p_amount <= 0 THEN
            RAISE_APPLICATION_ERROR(-20401, 'Payment amount must be positive');
        END IF;

        INSERT INTO payments (
            payment_id, order_id, customer_id, payment_method, amount,
            paid_at, confirmation, created_at, processor_transaction_id,
            payment_status, failure_reason
        ) VALUES (
            v_payment_id, p_order_id, p_customer_id, p_payment_method, p_amount,
            p_paid_at, p_confirmation, SYSTIMESTAMP, p_processor_transaction_id,
            p_payment_status, p_failure_reason
        );
        RETURN v_payment_id;
    END record_payment;

    PROCEDURE update_payment_status(
        p_payment_id IN NUMBER,
        p_status IN VARCHAR2,
        p_confirmation IN VARCHAR2,
        p_failure_reason IN VARCHAR2,
        p_paid_at IN TIMESTAMP
    ) IS
    BEGIN
        UPDATE payments
           SET payment_status = p_status,
               confirmation = NVL(p_confirmation, confirmation),
               failure_reason = p_failure_reason,
               paid_at = NVL(p_paid_at, paid_at)
         WHERE payment_id = p_payment_id;
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20402, 'Payment was not found');
        END IF;
    END update_payment_status;

    FUNCTION retry_payment(
        p_payment_id IN NUMBER,
        p_idempotency_key IN VARCHAR2
    ) RETURN NUMBER IS
        v_attempt_id NUMBER;
        v_attempt_number NUMBER;
        v_count NUMBER;
    BEGIN
        BEGIN
            SELECT payment_attempt_id
              INTO v_attempt_id
              FROM payment_attempts
             WHERE idempotency_key = p_idempotency_key;
            RETURN v_attempt_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN NULL;
        END;

        SELECT COUNT(*) INTO v_count
          FROM payments
         WHERE payment_id = p_payment_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20403, 'Payment was not found');
        END IF;

        SELECT NVL(MAX(attempt_number), 0) + 1
          INTO v_attempt_number
          FROM payment_attempts
         WHERE payment_id = p_payment_id;

        v_attempt_id := payment_attempt_seq.NEXTVAL;
        INSERT INTO payment_attempts (
            payment_attempt_id, payment_id, attempt_number, idempotency_key,
            attempt_status, processor_transaction_id, failure_reason, attempted_at
        ) VALUES (
            v_attempt_id, p_payment_id, v_attempt_number, p_idempotency_key,
            'STARTED', NULL, NULL, SYSTIMESTAMP
        );
        RETURN v_attempt_id;
    END retry_payment;

    FUNCTION request_refund(
        p_payment_id IN NUMBER,
        p_amount IN NUMBER,
        p_reason IN VARCHAR2,
        p_idempotency_key IN VARCHAR2
    ) RETURN NUMBER IS
        v_refund_id NUMBER;
        v_payment_amount NUMBER;
        v_payment_status VARCHAR2(30);
        v_refunded NUMBER;
    BEGIN
        BEGIN
            SELECT refund_id
              INTO v_refund_id
              FROM refunds
             WHERE idempotency_key = p_idempotency_key;
            RETURN v_refund_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN NULL;
        END;

        SELECT amount, payment_status
          INTO v_payment_amount, v_payment_status
          FROM payments
         WHERE payment_id = p_payment_id
           FOR UPDATE;

        IF v_payment_status NOT IN ('CAPTURED', 'SETTLED', 'PARTIALLY_REFUNDED') THEN
            RAISE_APPLICATION_ERROR(-20404, 'Payment status does not permit refunds');
        END IF;

        SELECT NVL(SUM(amount), 0)
          INTO v_refunded
          FROM refunds
         WHERE payment_id = p_payment_id
           AND refund_status NOT IN ('REJECTED', 'FAILED', 'CANCELLED');

        IF p_amount <= 0 OR p_amount + v_refunded > v_payment_amount THEN
            RAISE_APPLICATION_ERROR(-20405, 'Refund exceeds available payment amount');
        END IF;

        v_refund_id := refund_seq.NEXTVAL;
        INSERT INTO refunds (
            refund_id, payment_id, amount, reason, refund_status,
            processor_refund_id, idempotency_key, requested_at, processed_at
        ) VALUES (
            v_refund_id, p_payment_id, p_amount, p_reason, 'PENDING',
            NULL, p_idempotency_key, SYSTIMESTAMP, NULL
        );
        RETURN v_refund_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20406, 'Payment was not found');
    END request_refund;

    PROCEDURE update_refund_status(
        p_refund_id IN NUMBER,
        p_status IN VARCHAR2,
        p_processor_refund_id IN VARCHAR2
    ) IS
    BEGIN
        UPDATE refunds
           SET refund_status = p_status,
               processor_refund_id = NVL(p_processor_refund_id, processor_refund_id),
               processed_at = CASE
                   WHEN p_status IN ('COMPLETED', 'REJECTED', 'FAILED', 'CANCELLED')
                       THEN SYSTIMESTAMP
                   ELSE processed_at
               END
         WHERE refund_id = p_refund_id;
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20407, 'Refund was not found');
        END IF;
    END update_refund_status;

    FUNCTION queue_fraud_review(
        p_payment_id IN NUMBER,
        p_order_id IN NUMBER,
        p_customer_id IN NUMBER,
        p_risk_score IN NUMBER,
        p_risk_reason IN VARCHAR2
    ) RETURN NUMBER IS
        v_review_id NUMBER := fraud_review_seq.NEXTVAL;
    BEGIN
        INSERT INTO fraud_review_queue (
            fraud_review_id, payment_id, order_id, customer_id,
            risk_score, risk_reason, review_status, queued_at
        ) VALUES (
            v_review_id, p_payment_id, p_order_id, p_customer_id,
            p_risk_score, p_risk_reason, 'PENDING', SYSTIMESTAMP
        );
        RETURN v_review_id;
    END queue_fraud_review;

    PROCEDURE review_fraud(
        p_fraud_review_id IN NUMBER,
        p_decision IN VARCHAR2,
        p_reviewer IN VARCHAR2,
        p_notes IN VARCHAR2
    ) IS
        v_status VARCHAR2(30);
    BEGIN
        v_status := CASE UPPER(p_decision)
            WHEN 'APPROVE' THEN 'APPROVED'
            WHEN 'REJECT' THEN 'REJECTED'
            ELSE NULL
        END;
        IF v_status IS NULL THEN
            RAISE_APPLICATION_ERROR(-20408, 'Invalid fraud review decision');
        END IF;

        UPDATE fraud_review_queue
           SET review_status = v_status,
               reviewed_at = SYSTIMESTAMP,
               reviewed_by = p_reviewer,
               review_notes = p_notes
         WHERE fraud_review_id = p_fraud_review_id
           AND review_status IN ('PENDING', 'IN_REVIEW');
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20409, 'Open fraud review was not found');
        END IF;
    END review_fraud;
END payment_pkg;
/
