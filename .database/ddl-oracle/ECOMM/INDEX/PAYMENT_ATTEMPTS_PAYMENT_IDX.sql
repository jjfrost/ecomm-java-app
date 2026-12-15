-- The visible unique index already covers these keys; Oracle requires this duplicate to be invisible.
CREATE INDEX ECOMM.PAYMENT_ATTEMPTS_PAYMENT_IDX
    ON ECOMM.PAYMENT_ATTEMPTS (
        PAYMENT_ID,
        ATTEMPT_NUMBER
    )
    INVISIBLE;
