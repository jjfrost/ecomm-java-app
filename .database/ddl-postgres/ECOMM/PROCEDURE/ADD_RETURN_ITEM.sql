CREATE PROCEDURE ecomm.add_return_item(IN p_return_request_id bigint, IN p_order_item_id bigint, IN p_product_id bigint, IN p_quantity integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_order_id bigint;
    v_return_status character varying(30);
    v_item_order_id bigint;
    v_item_product_id bigint;
    v_ordered_quantity numeric;
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Return item quantity must be greater than zero';
    END IF;

    SELECT order_id, return_status
      INTO v_order_id, v_return_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_return_status <> 'REQUESTED' THEN
        RAISE EXCEPTION 'Items can only be added to a requested return';
    END IF;

    SELECT order_id, product_id, quantity
      INTO v_item_order_id, v_item_product_id, v_ordered_quantity
      FROM ecomm.order_items
     WHERE order_item_id = p_order_item_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order item ID % was not found', p_order_item_id;
    END IF;
    IF v_item_order_id <> v_order_id OR v_item_product_id <> p_product_id THEN
        RAISE EXCEPTION 'Return item does not match its return order';
    END IF;
    IF p_quantity > v_ordered_quantity THEN
        RAISE EXCEPTION 'Return quantity exceeds ordered quantity';
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.return_items
         WHERE return_request_id = p_return_request_id
           AND order_item_id = p_order_item_id
    ) THEN
        RAISE EXCEPTION 'Order item ID % already belongs to this return',
            p_order_item_id;
    END IF;

    INSERT INTO ecomm.return_items (
        return_item_id,
        return_request_id,
        order_item_id,
        product_id,
        quantity,
        item_condition,
        disposition,
        refund_amount
    )
    VALUES (
        nextval('ecomm.return_item_seq'),
        p_return_request_id,
        p_order_item_id,
        p_product_id,
        p_quantity,
        NULL,
        'PENDING',
        NULL
    );
END;
$procedure$;
