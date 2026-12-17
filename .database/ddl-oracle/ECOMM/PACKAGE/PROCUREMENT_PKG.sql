CREATE OR REPLACE PACKAGE ECOMM.procurement_pkg AS
    FUNCTION create_purchase_order(
        p_supplier_id IN NUMBER,
        p_warehouse_id IN NUMBER,
        p_expected_date IN DATE,
        p_tax_amount IN NUMBER,
        p_shipping_amount IN NUMBER,
        p_created_by IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE add_purchase_order_item(
        p_purchase_order_id IN NUMBER,
        p_supplier_product_id IN NUMBER,
        p_quantity IN NUMBER
    );
    PROCEDURE submit_purchase_order(p_purchase_order_id IN NUMBER);
    PROCEDURE approve_purchase_order(
        p_purchase_order_id IN NUMBER,
        p_approved_by IN VARCHAR2
    );
    FUNCTION receive_goods(
        p_purchase_order_id IN NUMBER,
        p_purchase_order_item_id IN NUMBER,
        p_received_quantity IN NUMBER,
        p_rejected_quantity IN NUMBER,
        p_receipt_reference IN VARCHAR2,
        p_received_by IN VARCHAR2,
        p_received_at IN TIMESTAMP,
        p_notes IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE cancel_purchase_order(
        p_purchase_order_id IN NUMBER,
        p_reason IN VARCHAR2
    );
    PROCEDURE close_purchase_order(p_purchase_order_id IN NUMBER);
END procurement_pkg;
/
