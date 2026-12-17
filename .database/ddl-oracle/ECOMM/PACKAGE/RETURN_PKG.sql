CREATE OR REPLACE PACKAGE ECOMM.return_pkg AS
    FUNCTION create_return(
        p_order_id IN NUMBER,
        p_customer_id IN NUMBER,
        p_return_reason IN VARCHAR2,
        p_customer_notes IN VARCHAR2
    ) RETURN NUMBER;
    PROCEDURE add_return_item(
        p_return_request_id IN NUMBER,
        p_order_item_id IN NUMBER,
        p_product_id IN NUMBER,
        p_quantity IN NUMBER
    );
    PROCEDURE authorize_return(
        p_return_request_id IN NUMBER,
        p_approved IN VARCHAR2,
        p_reviewed_by IN VARCHAR2,
        p_review_notes IN VARCHAR2
    );
    PROCEDURE receive_return(
        p_return_request_id IN NUMBER,
        p_received_at IN TIMESTAMP,
        p_received_by IN VARCHAR2
    );
    PROCEDURE set_item_disposition(
        p_return_request_id IN NUMBER,
        p_return_item_id IN NUMBER,
        p_disposition IN VARCHAR2,
        p_item_condition IN VARCHAR2,
        p_refund_amount IN NUMBER
    );
    PROCEDURE complete_return(p_return_request_id IN NUMBER);
    PROCEDURE cancel_return(p_return_request_id IN NUMBER, p_reason IN VARCHAR2);
END return_pkg;
/
