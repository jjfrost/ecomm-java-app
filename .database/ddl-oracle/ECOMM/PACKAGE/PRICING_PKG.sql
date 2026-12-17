CREATE OR REPLACE PACKAGE ECOMM.pricing_pkg AS
    FUNCTION get_effective_price(
        p_product_id IN NUMBER,
        p_quantity IN NUMBER,
        p_customer_id IN NUMBER,
        p_coupon_code IN VARCHAR2,
        p_as_of IN TIMESTAMP
    ) RETURN NUMBER;
    FUNCTION validate_coupon(
        p_coupon_code IN VARCHAR2,
        p_customer_id IN NUMBER,
        p_subtotal IN NUMBER,
        p_as_of IN TIMESTAMP
    ) RETURN NUMBER;
END pricing_pkg;
/
