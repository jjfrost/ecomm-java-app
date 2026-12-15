CREATE PROCEDURE ecomm.add_order_item(IN p_order_id bigint, IN p_product_id bigint, IN p_quantity numeric, IN p_unit_price numeric)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_order_status character varying(20);
    v_order_total numeric;
    v_existing_total numeric;
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Order item quantity must be greater than zero';
    END IF;
    IF p_unit_price IS NULL OR p_unit_price < 0 THEN
        RAISE EXCEPTION 'Order item price must be nonnegative';
    END IF;

    SELECT status, total_amount
      INTO v_order_status, v_order_total
      FROM ecomm.orders
     WHERE order_id = p_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_status <> 'PENDING' THEN
        RAISE EXCEPTION 'Items can only be added to a pending order';
    END IF;

    PERFORM 1
      FROM ecomm.products
     WHERE product_id = p_product_id
       AND is_active = 'Y';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active product ID % was not found', p_product_id;
    END IF;

    IF EXISTS (
        SELECT 1
          FROM ecomm.order_items
         WHERE order_id = p_order_id
           AND product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'Product ID % already belongs to order ID %',
            p_product_id, p_order_id;
    END IF;

    SELECT COALESCE(sum(quantity * unit_price), 0)
      INTO v_existing_total
      FROM ecomm.order_items
     WHERE order_id = p_order_id;
    IF round(v_existing_total + (p_quantity * p_unit_price), 2)
       > round(v_order_total, 2) THEN
        RAISE EXCEPTION 'Order item would exceed the submitted order total';
    END IF;

    INSERT INTO ecomm.order_items (
        order_item_id,
        order_id,
        product_id,
        quantity,
        unit_price
    )
    VALUES (
        nextval('ecomm.order_item_seq'),
        p_order_id,
        p_product_id,
        p_quantity,
        p_unit_price
    );
END;
$procedure$;
