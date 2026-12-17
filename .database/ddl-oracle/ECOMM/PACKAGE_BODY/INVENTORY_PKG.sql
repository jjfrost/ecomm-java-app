CREATE OR REPLACE PACKAGE BODY ECOMM.inventory_pkg AS
    PROCEDURE add_movement(
        p_inventory_id IN NUMBER,
        p_movement_type IN VARCHAR2,
        p_quantity IN NUMBER,
        p_reference_type IN VARCHAR2,
        p_reference_id IN NUMBER,
        p_reason IN VARCHAR2,
        p_performed_by IN VARCHAR2
    ) IS
    BEGIN
        INSERT INTO stock_movements (
            movement_id, inventory_id, movement_type, quantity,
            reference_type, reference_id, reason, performed_by, created_at
        ) VALUES (
            stock_movement_seq.NEXTVAL, p_inventory_id, p_movement_type,
            ABS(p_quantity), p_reference_type, p_reference_id, p_reason,
            p_performed_by, SYSTIMESTAMP
        );
    END add_movement;

    PROCEDURE receive_stock(
        p_inventory_id IN NUMBER,
        p_quantity IN NUMBER,
        p_reference IN VARCHAR2,
        p_performed_by IN VARCHAR2
    ) IS
        v_on_hand NUMBER;
        v_maximum NUMBER;
    BEGIN
        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20101, 'Receipt quantity must be positive');
        END IF;

        SELECT quantity_on_hand, maximum_stock
          INTO v_on_hand, v_maximum
          FROM inventory
         WHERE inventory_id = p_inventory_id
           FOR UPDATE;

        IF v_on_hand + p_quantity > v_maximum THEN
            RAISE_APPLICATION_ERROR(-20102, 'Receipt exceeds maximum stock');
        END IF;

        UPDATE inventory
           SET quantity_on_hand = quantity_on_hand + p_quantity,
               last_updated = SYSTIMESTAMP
         WHERE inventory_id = p_inventory_id;

        add_movement(
            p_inventory_id, 'RECEIPT', p_quantity, 'RECEIPT', NULL,
            p_reference, p_performed_by
        );
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20103, 'Inventory record was not found');
    END receive_stock;

    PROCEDURE adjust_stock(
        p_inventory_id IN NUMBER,
        p_quantity_delta IN NUMBER,
        p_reason IN VARCHAR2,
        p_performed_by IN VARCHAR2
    ) IS
        v_on_hand NUMBER;
        v_reserved NUMBER;
        v_maximum NUMBER;
    BEGIN
        IF p_quantity_delta IS NULL OR p_quantity_delta = 0 THEN
            RAISE_APPLICATION_ERROR(-20104, 'Adjustment cannot be zero');
        END IF;

        SELECT quantity_on_hand, quantity_reserved, maximum_stock
          INTO v_on_hand, v_reserved, v_maximum
          FROM inventory
         WHERE inventory_id = p_inventory_id
           FOR UPDATE;

        IF v_on_hand + p_quantity_delta < v_reserved THEN
            RAISE_APPLICATION_ERROR(-20105, 'Adjustment violates reserved stock');
        END IF;
        IF v_on_hand + p_quantity_delta > v_maximum THEN
            RAISE_APPLICATION_ERROR(-20106, 'Adjustment exceeds maximum stock');
        END IF;

        UPDATE inventory
           SET quantity_on_hand = quantity_on_hand + p_quantity_delta,
               last_updated = SYSTIMESTAMP
         WHERE inventory_id = p_inventory_id;

        add_movement(
            p_inventory_id,
            CASE WHEN p_quantity_delta > 0
                 THEN 'ADJUSTMENT_INCREASE' ELSE 'ADJUSTMENT_DECREASE' END,
            p_quantity_delta, 'ADJUSTMENT', NULL, p_reason, p_performed_by
        );
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20107, 'Inventory record was not found');
    END adjust_stock;

    FUNCTION reserve_stock(
        p_inventory_id IN NUMBER,
        p_order_id IN NUMBER,
        p_quantity IN NUMBER,
        p_expires_at IN TIMESTAMP,
        p_performed_by IN VARCHAR2
    ) RETURN NUMBER IS
        v_on_hand NUMBER;
        v_reserved NUMBER;
        v_reservation_id NUMBER;
    BEGIN
        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20108, 'Reservation quantity must be positive');
        END IF;

        SELECT quantity_on_hand, quantity_reserved
          INTO v_on_hand, v_reserved
          FROM inventory
         WHERE inventory_id = p_inventory_id
           FOR UPDATE;

        IF p_quantity > v_on_hand - v_reserved THEN
            RAISE_APPLICATION_ERROR(-20109, 'Insufficient available stock');
        END IF;

        v_reservation_id := inventory_reservation_seq.NEXTVAL;
        INSERT INTO inventory_reservations (
            reservation_id, inventory_id, order_id, quantity, status,
            expires_at, created_at, released_at
        ) VALUES (
            v_reservation_id, p_inventory_id, p_order_id, p_quantity, 'ACTIVE',
            p_expires_at, SYSTIMESTAMP, NULL
        );

        UPDATE inventory
           SET quantity_reserved = quantity_reserved + p_quantity,
               last_updated = SYSTIMESTAMP
         WHERE inventory_id = p_inventory_id;

        add_movement(
            p_inventory_id, 'RESERVATION', p_quantity, 'ORDER', p_order_id,
            NULL, p_performed_by
        );
        RETURN v_reservation_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20110, 'Inventory record was not found');
    END reserve_stock;

    PROCEDURE release_stock(
        p_reservation_id IN NUMBER,
        p_reason IN VARCHAR2,
        p_performed_by IN VARCHAR2
    ) IS
        v_inventory_id NUMBER;
        v_order_id NUMBER;
        v_quantity NUMBER;
        v_status VARCHAR2(20);
    BEGIN
        SELECT inventory_id, order_id, quantity, status
          INTO v_inventory_id, v_order_id, v_quantity, v_status
          FROM inventory_reservations
         WHERE reservation_id = p_reservation_id
           FOR UPDATE;

        IF v_status <> 'ACTIVE' THEN
            RAISE_APPLICATION_ERROR(-20111, 'Reservation is not active');
        END IF;

        UPDATE inventory
           SET quantity_reserved = GREATEST(0, quantity_reserved - v_quantity),
               last_updated = SYSTIMESTAMP
         WHERE inventory_id = v_inventory_id;

        UPDATE inventory_reservations
           SET status = 'RELEASED',
               released_at = SYSTIMESTAMP
         WHERE reservation_id = p_reservation_id;

        add_movement(
            v_inventory_id, 'RELEASE', v_quantity, 'ORDER', v_order_id,
            p_reason, p_performed_by
        );
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20112, 'Reservation was not found');
    END release_stock;
END inventory_pkg;
/
