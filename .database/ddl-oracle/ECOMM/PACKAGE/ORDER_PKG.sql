CREATE OR REPLACE PACKAGE ECOMM.order_pkg AS
    FUNCTION submit_order(
        p_customer_id IN NUMBER,
        p_cart_id IN NUMBER,
        p_total_amount IN NUMBER,
        p_requested_by IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE add_order_item(
        p_order_id IN NUMBER,
        p_product_id IN NUMBER,
        p_quantity IN NUMBER,
        p_unit_price IN NUMBER
    );
    PROCEDURE update_status(
        p_order_id IN NUMBER,
        p_status IN VARCHAR2,
        p_changed_by IN VARCHAR2,
        p_notes IN VARCHAR2
    );
    PROCEDURE cancel_order(
        p_order_id IN NUMBER,
        p_reason IN VARCHAR2,
        p_changed_by IN VARCHAR2
    );
END order_pkg;
/
