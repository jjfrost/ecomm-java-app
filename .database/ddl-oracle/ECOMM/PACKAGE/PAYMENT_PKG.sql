CREATE OR REPLACE PACKAGE ECOMM.payment_pkg AS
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
    ) RETURN NUMBER;
    PROCEDURE update_payment_status(
        p_payment_id IN NUMBER,
        p_status IN VARCHAR2,
        p_confirmation IN VARCHAR2,
        p_failure_reason IN VARCHAR2,
        p_paid_at IN TIMESTAMP
    );
    FUNCTION retry_payment(
        p_payment_id IN NUMBER,
        p_idempotency_key IN VARCHAR2
    ) RETURN NUMBER;
    FUNCTION request_refund(
        p_payment_id IN NUMBER,
        p_amount IN NUMBER,
        p_reason IN VARCHAR2,
        p_idempotency_key IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE update_refund_status(
        p_refund_id IN NUMBER,
        p_status IN VARCHAR2,
        p_processor_refund_id IN VARCHAR2
    );
    FUNCTION queue_fraud_review(
        p_payment_id IN NUMBER,
        p_order_id IN NUMBER,
        p_customer_id IN NUMBER,
        p_risk_score IN NUMBER,
        p_risk_reason IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE review_fraud(
        p_fraud_review_id IN NUMBER,
        p_decision IN VARCHAR2,
        p_reviewer IN VARCHAR2,
        p_notes IN VARCHAR2
    );
END payment_pkg;
/
