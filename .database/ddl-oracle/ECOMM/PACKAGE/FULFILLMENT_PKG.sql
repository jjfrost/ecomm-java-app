CREATE OR REPLACE PACKAGE ECOMM.fulfillment_pkg AS
    FUNCTION create_shipment(
        p_order_id IN NUMBER,
        p_warehouse_id IN NUMBER,
        p_carrier_code IN VARCHAR2,
        p_service_level IN VARCHAR2,
        p_tracking_number IN VARCHAR2,
        p_estimated_delivery_at IN TIMESTAMP
    ) RETURN NUMBER;
    PROCEDURE add_shipment_item(
        p_shipment_id IN NUMBER,
        p_order_item_id IN NUMBER,
        p_product_id IN NUMBER,
        p_quantity IN NUMBER
    );
    PROCEDURE assign_tracking(
        p_shipment_id IN NUMBER,
        p_tracking_number IN VARCHAR2,
        p_estimated_delivery_at IN TIMESTAMP
    );
    PROCEDURE ready_shipment(p_shipment_id IN NUMBER);
    PROCEDURE dispatch_shipment(p_shipment_id IN NUMBER, p_shipped_at IN TIMESTAMP);
    FUNCTION record_carrier_event(
        p_shipment_id IN NUMBER,
        p_event_code IN VARCHAR2,
        p_event_description IN VARCHAR2,
        p_event_location IN VARCHAR2,
        p_event_time IN TIMESTAMP
    ) RETURN NUMBER;
    PROCEDURE cancel_shipment(p_shipment_id IN NUMBER, p_reason IN VARCHAR2);
END fulfillment_pkg;
/
