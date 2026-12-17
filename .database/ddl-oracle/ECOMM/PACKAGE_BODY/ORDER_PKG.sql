CREATE OR REPLACE PACKAGE BODY ECOMM.order_pkg AS
    FUNCTION transition_allowed(
        p_current IN VARCHAR2,
        p_target IN VARCHAR2
    ) RETURN BOOLEAN IS
    BEGIN
        RETURN (p_current = 'PENDING' AND p_target IN ('CONFIRMED', 'CANCELLED'))
            OR (p_current = 'CONFIRMED' AND p_target IN ('PROCESSING', 'CANCELLED'))
            OR (p_current = 'PROCESSING' AND p_target IN ('SHIPPED', 'CANCELLED'))
            OR (p_current = 'SHIPPED' AND p_target = 'DELIVERED');
    END transition_allowed;

    FUNCTION submit_order(
        p_customer_id IN NUMBER,
        p_cart_id IN NUMBER,
        p_total_amount IN NUMBER,
        p_requested_by IN VARCHAR2
    ) RETURN NUMBER IS
        v_order_id NUMBER;
        v_count NUMBER;
    BEGIN
        IF p_total_amount IS NULL OR p_total_amount < 0 THEN
            RAISE_APPLICATION_ERROR(-20301, 'Order total cannot be negative');
        END IF;

        SELECT COUNT(*) INTO v_count
          FROM customers
         WHERE customer_id = p_customer_id
           AND is_active = 'Y';
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20302, 'Active customer was not found');
        END IF;

        SELECT COUNT(*) INTO v_count
          FROM shopping_carts
         WHERE cart_id = p_cart_id
           AND customer_id = p_customer_id
           AND status = 'ACTIVE';
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20303, 'Active cart was not found');
        END IF;

        v_order_id := order_seq.NEXTVAL;
        INSERT INTO orders (
            order_id, customer_id, order_date, status, total_amount,
            created_at, updated_at
        ) VALUES (
            v_order_id, p_customer_id, SYSTIMESTAMP, 'PENDING', p_total_amount,
            SYSTIMESTAMP, SYSTIMESTAMP
        );

        INSERT INTO order_status_history (
            history_id, order_id, previous_status, new_status,
            changed_at, changed_by, notes
        ) VALUES (
            order_status_history_seq.NEXTVAL, v_order_id, NULL, 'PENDING',
            SYSTIMESTAMP, p_requested_by, 'Order submitted from cart ' || p_cart_id
        );

        UPDATE shopping_carts
           SET status = 'CHECKED_OUT',
               updated_at = SYSTIMESTAMP
         WHERE cart_id = p_cart_id;

        RETURN v_order_id;
    END submit_order;

    PROCEDURE add_order_item(
        p_order_id IN NUMBER,
        p_product_id IN NUMBER,
        p_quantity IN NUMBER,
        p_unit_price IN NUMBER
    ) IS
    BEGIN
        IF p_quantity <= 0 OR p_unit_price < 0 THEN
            RAISE_APPLICATION_ERROR(-20304, 'Invalid order item quantity or price');
        END IF;

        INSERT INTO order_items (
            order_item_id, order_id, product_id, quantity, unit_price
        ) VALUES (
            order_item_seq.NEXTVAL, p_order_id, p_product_id,
            p_quantity, p_unit_price
        );
    END add_order_item;

    PROCEDURE update_status(
        p_order_id IN NUMBER,
        p_status IN VARCHAR2,
        p_changed_by IN VARCHAR2,
        p_notes IN VARCHAR2
    ) IS
        v_current VARCHAR2(20);
    BEGIN
        SELECT status
          INTO v_current
          FROM orders
         WHERE order_id = p_order_id
           FOR UPDATE;

        IF NOT transition_allowed(v_current, p_status) THEN
            RAISE_APPLICATION_ERROR(
                -20305, 'Invalid order transition from ' || v_current || ' to ' || p_status
            );
        END IF;

        UPDATE orders
           SET status = p_status,
               updated_at = SYSTIMESTAMP
         WHERE order_id = p_order_id;

        INSERT INTO order_status_history (
            history_id, order_id, previous_status, new_status,
            changed_at, changed_by, notes
        ) VALUES (
            order_status_history_seq.NEXTVAL, p_order_id, v_current, p_status,
            SYSTIMESTAMP, p_changed_by, p_notes
        );
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20306, 'Order was not found');
    END update_status;

    PROCEDURE cancel_order(
        p_order_id IN NUMBER,
        p_reason IN VARCHAR2,
        p_changed_by IN VARCHAR2
    ) IS
    BEGIN
        update_status(p_order_id, 'CANCELLED', p_changed_by, p_reason);
    END cancel_order;
END order_pkg;
/
