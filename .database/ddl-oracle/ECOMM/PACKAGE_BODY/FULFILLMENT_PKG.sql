CREATE OR REPLACE PACKAGE BODY ECOMM.fulfillment_pkg AS
    FUNCTION create_shipment(
        p_order_id IN NUMBER,
        p_warehouse_id IN NUMBER,
        p_carrier_code IN VARCHAR2,
        p_service_level IN VARCHAR2,
        p_tracking_number IN VARCHAR2,
        p_estimated_delivery_at IN TIMESTAMP
    ) RETURN NUMBER IS
        v_shipment_id NUMBER := shipment_seq.NEXTVAL;
    BEGIN
        INSERT INTO shipments (
            shipment_id, order_id, warehouse_id, carrier_code, service_level,
            tracking_number, shipment_status, shipped_at,
            estimated_delivery_at, delivered_at, created_at, updated_at
        ) VALUES (
            v_shipment_id, p_order_id, p_warehouse_id, p_carrier_code,
            p_service_level, p_tracking_number, 'PENDING', NULL,
            p_estimated_delivery_at, NULL, SYSTIMESTAMP, SYSTIMESTAMP
        );
        RETURN v_shipment_id;
    END create_shipment;

    PROCEDURE add_shipment_item(
        p_shipment_id IN NUMBER,
        p_order_item_id IN NUMBER,
        p_product_id IN NUMBER,
        p_quantity IN NUMBER
    ) IS
    BEGIN
        IF p_quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20501, 'Shipment quantity must be positive');
        END IF;
        INSERT INTO shipment_items (
            shipment_item_id, shipment_id, order_item_id, product_id, quantity
        ) VALUES (
            shipment_item_seq.NEXTVAL, p_shipment_id, p_order_item_id,
            p_product_id, p_quantity
        );
    END add_shipment_item;

    PROCEDURE assign_tracking(
        p_shipment_id IN NUMBER,
        p_tracking_number IN VARCHAR2,
        p_estimated_delivery_at IN TIMESTAMP
    ) IS
    BEGIN
        UPDATE shipments
           SET tracking_number = p_tracking_number,
               estimated_delivery_at = p_estimated_delivery_at,
               updated_at = SYSTIMESTAMP
         WHERE shipment_id = p_shipment_id
           AND shipment_status IN ('PENDING', 'READY');
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20502, 'Pending shipment was not found');
        END IF;
    END assign_tracking;

    PROCEDURE ready_shipment(p_shipment_id IN NUMBER) IS
    BEGIN
        UPDATE shipments
           SET shipment_status = 'READY',
               updated_at = SYSTIMESTAMP
         WHERE shipment_id = p_shipment_id
           AND shipment_status = 'PENDING';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20503, 'Pending shipment was not found');
        END IF;
    END ready_shipment;

    PROCEDURE dispatch_shipment(p_shipment_id IN NUMBER, p_shipped_at IN TIMESTAMP) IS
    BEGIN
        UPDATE shipments
           SET shipment_status = 'SHIPPED',
               shipped_at = p_shipped_at,
               updated_at = SYSTIMESTAMP
         WHERE shipment_id = p_shipment_id
           AND shipment_status = 'READY';
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20504, 'Ready shipment was not found');
        END IF;
    END dispatch_shipment;

    FUNCTION record_carrier_event(
        p_shipment_id IN NUMBER,
        p_event_code IN VARCHAR2,
        p_event_description IN VARCHAR2,
        p_event_location IN VARCHAR2,
        p_event_time IN TIMESTAMP
    ) RETURN NUMBER IS
        v_event_id NUMBER := carrier_event_seq.NEXTVAL;
        v_status VARCHAR2(30);
    BEGIN
        INSERT INTO carrier_events (
            carrier_event_id, shipment_id, event_code, event_description,
            event_location, event_time, received_at
        ) VALUES (
            v_event_id, p_shipment_id, p_event_code, p_event_description,
            p_event_location, p_event_time, SYSTIMESTAMP
        );

        v_status := CASE p_event_code
            WHEN 'PICKED_UP' THEN 'IN_TRANSIT'
            WHEN 'IN_TRANSIT' THEN 'IN_TRANSIT'
            WHEN 'OUT_FOR_DELIVERY' THEN 'IN_TRANSIT'
            WHEN 'DELIVERED' THEN 'DELIVERED'
            WHEN 'DELIVERY_EXCEPTION' THEN 'EXCEPTION'
            ELSE NULL
        END;

        IF v_status IS NOT NULL THEN
            UPDATE shipments
               SET shipment_status = v_status,
                   delivered_at = CASE WHEN v_status = 'DELIVERED'
                                       THEN p_event_time ELSE delivered_at END,
                   updated_at = SYSTIMESTAMP
             WHERE shipment_id = p_shipment_id;
        END IF;
        RETURN v_event_id;
    END record_carrier_event;

    PROCEDURE cancel_shipment(p_shipment_id IN NUMBER, p_reason IN VARCHAR2) IS
    BEGIN
        UPDATE shipments
           SET shipment_status = 'CANCELLED',
               updated_at = SYSTIMESTAMP
         WHERE shipment_id = p_shipment_id
           AND shipment_status NOT IN ('DELIVERED', 'CANCELLED');
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20505, 'Cancellable shipment was not found');
        END IF;
    END cancel_shipment;
END fulfillment_pkg;
/
