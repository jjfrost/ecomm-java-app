CREATE OR REPLACE PACKAGE BODY ECOMM.procurement_pkg AS
    FUNCTION create_purchase_order(
        p_supplier_id IN NUMBER,
        p_warehouse_id IN NUMBER,
        p_expected_date IN DATE,
        p_tax_amount IN NUMBER,
        p_shipping_amount IN NUMBER,
        p_created_by IN VARCHAR2
    ) RETURN NUMBER IS
        v_id NUMBER := purchase_order_seq.NEXTVAL;
    BEGIN
        IF p_expected_date < TRUNC(SYSDATE) THEN
            RAISE_APPLICATION_ERROR(-20601, 'Expected date cannot be in the past');
        END IF;
        INSERT INTO purchase_orders (
            purchase_order_id, po_number, supplier_id, warehouse_id,
            purchase_order_status, order_date, expected_date, subtotal,
            tax_amount, shipping_amount, total_amount, created_by,
            approved_by, approved_at, created_at, updated_at
        ) VALUES (
            v_id, 'PO-' || TO_CHAR(v_id, 'FM0000000000'), p_supplier_id,
            p_warehouse_id, 'DRAFT', TRUNC(SYSDATE), p_expected_date, 0,
            NVL(p_tax_amount, 0), NVL(p_shipping_amount, 0),
            NVL(p_tax_amount, 0) + NVL(p_shipping_amount, 0), p_created_by,
            NULL, NULL, SYSTIMESTAMP, SYSTIMESTAMP
        );
        RETURN v_id;
    END create_purchase_order;

    PROCEDURE add_purchase_order_item(
        p_purchase_order_id IN NUMBER,
        p_supplier_product_id IN NUMBER,
        p_quantity IN NUMBER
    ) IS
        v_product_id NUMBER;
        v_unit_cost NUMBER;
        v_line_total NUMBER;
    BEGIN
        IF p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20602, 'Purchase quantity must be positive');
        END IF;
        SELECT product_id, unit_cost
          INTO v_product_id, v_unit_cost
          FROM supplier_products
         WHERE supplier_product_id = p_supplier_product_id
           AND active_flag = 'Y';

        v_line_total := v_unit_cost * p_quantity;
        INSERT INTO purchase_order_items (
            purchase_order_item_id, purchase_order_id, supplier_product_id,
            product_id, ordered_quantity, received_quantity,
            unit_cost, line_total
        ) VALUES (
            purchase_order_item_seq.NEXTVAL, p_purchase_order_id,
            p_supplier_product_id, v_product_id, p_quantity, 0,
            v_unit_cost, v_line_total
        );

        UPDATE purchase_orders
           SET subtotal = subtotal + v_line_total,
               total_amount = total_amount + v_line_total,
               updated_at = SYSTIMESTAMP
         WHERE purchase_order_id = p_purchase_order_id
           AND purchase_order_status = 'DRAFT';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20603, 'Draft purchase order was not found');
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20604, 'Active supplier product was not found');
    END add_purchase_order_item;

    PROCEDURE submit_purchase_order(p_purchase_order_id IN NUMBER) IS
    BEGIN
        UPDATE purchase_orders
           SET purchase_order_status = 'SUBMITTED',
               updated_at = SYSTIMESTAMP
         WHERE purchase_order_id = p_purchase_order_id
           AND purchase_order_status = 'DRAFT'
           AND subtotal > 0;
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20605, 'Submittable purchase order was not found');
        END IF;
    END submit_purchase_order;

    PROCEDURE approve_purchase_order(
        p_purchase_order_id IN NUMBER,
        p_approved_by IN VARCHAR2
    ) IS
    BEGIN
        UPDATE purchase_orders
           SET purchase_order_status = 'APPROVED',
               approved_by = p_approved_by,
               approved_at = SYSTIMESTAMP,
               updated_at = SYSTIMESTAMP
         WHERE purchase_order_id = p_purchase_order_id
           AND purchase_order_status = 'SUBMITTED';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20606, 'Submitted purchase order was not found');
        END IF;
    END approve_purchase_order;

    FUNCTION receive_goods(
        p_purchase_order_id IN NUMBER,
        p_purchase_order_item_id IN NUMBER,
        p_received_quantity IN NUMBER,
        p_rejected_quantity IN NUMBER,
        p_receipt_reference IN VARCHAR2,
        p_received_by IN VARCHAR2,
        p_received_at IN TIMESTAMP,
        p_notes IN VARCHAR2
    ) RETURN NUMBER IS
        v_id NUMBER := goods_receipt_seq.NEXTVAL;
        v_product_id NUMBER;
        v_ordered NUMBER;
        v_received NUMBER;
        v_remaining NUMBER;
    BEGIN
        SELECT product_id, ordered_quantity, received_quantity
          INTO v_product_id, v_ordered, v_received
          FROM purchase_order_items
         WHERE purchase_order_item_id = p_purchase_order_item_id
           AND purchase_order_id = p_purchase_order_id
           FOR UPDATE;

        IF p_received_quantity <= 0
           OR p_rejected_quantity < 0
           OR v_received + p_received_quantity > v_ordered THEN
            RAISE_APPLICATION_ERROR(-20607, 'Invalid received quantity');
        END IF;

        INSERT INTO goods_receipts (
            goods_receipt_id, purchase_order_id, purchase_order_item_id,
            product_id, received_quantity, rejected_quantity,
            receipt_reference, received_by, received_at, notes
        ) VALUES (
            v_id, p_purchase_order_id, p_purchase_order_item_id,
            v_product_id, p_received_quantity, p_rejected_quantity,
            p_receipt_reference, p_received_by, p_received_at, p_notes
        );

        UPDATE purchase_order_items
           SET received_quantity = received_quantity + p_received_quantity
         WHERE purchase_order_item_id = p_purchase_order_item_id;

        SELECT COUNT(*)
          INTO v_remaining
          FROM purchase_order_items
         WHERE purchase_order_id = p_purchase_order_id
           AND received_quantity < ordered_quantity;

        UPDATE purchase_orders
           SET purchase_order_status =
                   CASE WHEN v_remaining = 0 THEN 'RECEIVED'
                        ELSE 'PARTIALLY_RECEIVED' END,
               updated_at = SYSTIMESTAMP
         WHERE purchase_order_id = p_purchase_order_id
           AND purchase_order_status IN ('APPROVED', 'PARTIALLY_RECEIVED');
        RETURN v_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20608, 'Purchase order item was not found');
    END receive_goods;

    PROCEDURE cancel_purchase_order(
        p_purchase_order_id IN NUMBER,
        p_reason IN VARCHAR2
    ) IS
    BEGIN
        UPDATE purchase_orders
           SET purchase_order_status = 'CANCELLED',
               updated_at = SYSTIMESTAMP
         WHERE purchase_order_id = p_purchase_order_id
           AND purchase_order_status IN ('DRAFT', 'SUBMITTED', 'APPROVED');
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20609, 'Cancellable purchase order was not found');
        END IF;
    END cancel_purchase_order;

    PROCEDURE close_purchase_order(p_purchase_order_id IN NUMBER) IS
    BEGIN
        UPDATE purchase_orders
           SET purchase_order_status = 'CLOSED',
               updated_at = SYSTIMESTAMP
         WHERE purchase_order_id = p_purchase_order_id
           AND purchase_order_status = 'RECEIVED';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20610, 'Received purchase order was not found');
        END IF;
    END close_purchase_order;
END procurement_pkg;
/
