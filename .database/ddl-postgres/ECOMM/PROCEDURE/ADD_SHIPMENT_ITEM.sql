CREATE PROCEDURE ecomm.add_shipment_item(IN p_shipment_id bigint, IN p_order_item_id bigint, IN p_product_id bigint, IN p_quantity integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_order_id bigint;
    v_shipment_status character varying(30);
    v_item_order_id bigint;
    v_item_product_id bigint;
    v_ordered_quantity numeric;
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Shipment item quantity must be greater than zero';
    END IF;

    SELECT order_id, shipment_status
      INTO v_order_id, v_shipment_status
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_shipment_status <> 'PENDING' THEN
        RAISE EXCEPTION 'Items can only be added to a pending shipment';
    END IF;

    SELECT order_id, product_id, quantity
      INTO v_item_order_id, v_item_product_id, v_ordered_quantity
      FROM ecomm.order_items
     WHERE order_item_id = p_order_item_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order item ID % was not found', p_order_item_id;
    END IF;
    IF v_item_order_id <> v_order_id OR v_item_product_id <> p_product_id THEN
        RAISE EXCEPTION 'Shipment item does not match its shipment order';
    END IF;
    IF p_quantity > v_ordered_quantity THEN
        RAISE EXCEPTION 'Shipment quantity exceeds ordered quantity';
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.shipment_items
         WHERE order_item_id = p_order_item_id
    ) THEN
        RAISE EXCEPTION 'Order item ID % is already assigned to a shipment',
            p_order_item_id;
    END IF;

    INSERT INTO ecomm.shipment_items (
        shipment_item_id,
        shipment_id,
        order_item_id,
        product_id,
        quantity
    )
    VALUES (
        nextval('ecomm.shipment_item_seq'),
        p_shipment_id,
        p_order_item_id,
        p_product_id,
        p_quantity
    );
END;
$procedure$;
