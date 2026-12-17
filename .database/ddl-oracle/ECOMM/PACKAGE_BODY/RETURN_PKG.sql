CREATE OR REPLACE PACKAGE BODY ECOMM.return_pkg AS
    FUNCTION create_return(
        p_order_id IN NUMBER,
        p_customer_id IN NUMBER,
        p_return_reason IN VARCHAR2,
        p_customer_notes IN VARCHAR2
    ) RETURN NUMBER IS
        v_id NUMBER := return_request_seq.NEXTVAL;
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count
          FROM orders
         WHERE order_id = p_order_id
           AND customer_id = p_customer_id
           AND status IN ('SHIPPED', 'DELIVERED');
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20701, 'Returnable order was not found');
        END IF;

        INSERT INTO return_requests (
            return_request_id, order_id, customer_id, return_reason,
            return_status, authorization_code, customer_notes, requested_at
        ) VALUES (
            v_id, p_order_id, p_customer_id, p_return_reason,
            'REQUESTED', NULL, p_customer_notes, SYSTIMESTAMP
        );
        RETURN v_id;
    END create_return;

    PROCEDURE add_return_item(
        p_return_request_id IN NUMBER,
        p_order_item_id IN NUMBER,
        p_product_id IN NUMBER,
        p_quantity IN NUMBER
    ) IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count
          FROM return_requests rr
          JOIN order_items oi
            ON oi.order_id = rr.order_id
         WHERE rr.return_request_id = p_return_request_id
           AND oi.order_item_id = p_order_item_id
           AND oi.product_id = p_product_id
           AND p_quantity > 0
           AND p_quantity <= oi.quantity;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20702, 'Return item is not valid for the order');
        END IF;

        INSERT INTO return_items (
            return_item_id, return_request_id, order_item_id,
            product_id, quantity, item_condition, disposition, refund_amount
        ) VALUES (
            return_item_seq.NEXTVAL, p_return_request_id, p_order_item_id,
            p_product_id, p_quantity, NULL, 'PENDING', NULL
        );
    END add_return_item;

    PROCEDURE authorize_return(
        p_return_request_id IN NUMBER,
        p_approved IN VARCHAR2,
        p_reviewed_by IN VARCHAR2,
        p_review_notes IN VARCHAR2
    ) IS
    BEGIN
        UPDATE return_requests
           SET return_status = CASE WHEN p_approved = 'Y'
                                    THEN 'AUTHORIZED' ELSE 'REJECTED' END,
               authorization_code = CASE WHEN p_approved = 'Y'
                   THEN 'RMA-' || TO_CHAR(return_request_id, 'FM0000000000')
                   ELSE authorization_code END,
               authorized_at = CASE WHEN p_approved = 'Y'
                                    THEN SYSTIMESTAMP ELSE authorized_at END
         WHERE return_request_id = p_return_request_id
           AND return_status = 'REQUESTED';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20703, 'Requested return was not found');
        END IF;
    END authorize_return;

    PROCEDURE receive_return(
        p_return_request_id IN NUMBER,
        p_received_at IN TIMESTAMP,
        p_received_by IN VARCHAR2
    ) IS
    BEGIN
        UPDATE return_requests
           SET return_status = 'RECEIVED',
               received_at = p_received_at
         WHERE return_request_id = p_return_request_id
           AND return_status IN ('AUTHORIZED', 'IN_TRANSIT');
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20704, 'Authorized return was not found');
        END IF;
    END receive_return;

    PROCEDURE set_item_disposition(
        p_return_request_id IN NUMBER,
        p_return_item_id IN NUMBER,
        p_disposition IN VARCHAR2,
        p_item_condition IN VARCHAR2,
        p_refund_amount IN NUMBER
    ) IS
    BEGIN
        UPDATE return_items
           SET disposition = p_disposition,
               item_condition = p_item_condition,
               refund_amount = p_refund_amount
         WHERE return_item_id = p_return_item_id
           AND return_request_id = p_return_request_id;
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20705, 'Return item was not found');
        END IF;

        UPDATE return_requests
           SET return_status = 'INSPECTED'
         WHERE return_request_id = p_return_request_id
           AND return_status = 'RECEIVED';
    END set_item_disposition;

    PROCEDURE complete_return(p_return_request_id IN NUMBER) IS
        v_pending NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_pending
          FROM return_items
         WHERE return_request_id = p_return_request_id
           AND disposition = 'PENDING';
        IF v_pending > 0 THEN
            RAISE_APPLICATION_ERROR(-20706, 'All return items require disposition');
        END IF;

        UPDATE return_requests
           SET return_status = 'COMPLETED',
               completed_at = SYSTIMESTAMP
         WHERE return_request_id = p_return_request_id
           AND return_status = 'INSPECTED';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20707, 'Inspected return was not found');
        END IF;
    END complete_return;

    PROCEDURE cancel_return(p_return_request_id IN NUMBER, p_reason IN VARCHAR2) IS
    BEGIN
        UPDATE return_requests
           SET return_status = 'CANCELLED',
               completed_at = SYSTIMESTAMP
         WHERE return_request_id = p_return_request_id
           AND return_status IN ('REQUESTED', 'AUTHORIZED', 'IN_TRANSIT');
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20708, 'Cancellable return was not found');
        END IF;
    END cancel_return;
END return_pkg;
/
