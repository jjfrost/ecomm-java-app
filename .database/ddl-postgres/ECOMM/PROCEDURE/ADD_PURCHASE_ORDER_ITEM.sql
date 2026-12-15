CREATE PROCEDURE ecomm.add_purchase_order_item(IN p_purchase_order_id bigint, IN p_supplier_product_id bigint, IN p_quantity integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_purchase_order_status character varying(30);
    v_purchase_order_supplier_id bigint;
    v_supplier_id bigint;
    v_product_id bigint;
    v_unit_cost numeric;
    v_minimum_order_quantity integer;
    v_active_flag character(1);
    v_line_total numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Purchase order item quantity must be greater than zero';
    END IF;

    SELECT purchase_order_status, supplier_id
      INTO v_purchase_order_status, v_purchase_order_supplier_id
      FROM ecomm.purchase_orders
     WHERE purchase_order_id = p_purchase_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Purchase order ID % was not found',
            p_purchase_order_id;
    END IF;
    IF v_purchase_order_status <> 'DRAFT' THEN
        RAISE EXCEPTION 'Items can only be added to a draft purchase order';
    END IF;

    SELECT supplier_id,
           product_id,
           unit_cost,
           minimum_order_quantity,
           active_flag
      INTO v_supplier_id,
           v_product_id,
           v_unit_cost,
           v_minimum_order_quantity,
           v_active_flag
      FROM ecomm.supplier_products
     WHERE supplier_product_id = p_supplier_product_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Supplier product ID % was not found',
            p_supplier_product_id;
    END IF;
    IF v_supplier_id <> v_purchase_order_supplier_id THEN
        RAISE EXCEPTION 'Supplier product does not belong to the purchase order supplier';
    END IF;
    IF v_active_flag <> 'Y' THEN
        RAISE EXCEPTION 'Inactive supplier products cannot be ordered';
    END IF;
    IF p_quantity < v_minimum_order_quantity THEN
        RAISE EXCEPTION 'Quantity is below the supplier minimum of %',
            v_minimum_order_quantity;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.purchase_order_items
         WHERE purchase_order_id = p_purchase_order_id
           AND supplier_product_id = p_supplier_product_id
    ) THEN
        RAISE EXCEPTION 'Supplier product ID % already belongs to purchase order ID %',
            p_supplier_product_id, p_purchase_order_id;
    END IF;

    v_line_total := round(v_unit_cost * p_quantity, 2);
    INSERT INTO ecomm.purchase_order_items (
        purchase_order_item_id,
        purchase_order_id,
        supplier_product_id,
        product_id,
        ordered_quantity,
        received_quantity,
        unit_cost,
        line_total
    )
    VALUES (
        nextval('ecomm.purchase_order_item_seq'),
        p_purchase_order_id,
        p_supplier_product_id,
        v_product_id,
        p_quantity,
        0,
        v_unit_cost,
        v_line_total
    );

    UPDATE ecomm.purchase_orders
       SET subtotal = subtotal + v_line_total,
           total_amount = subtotal + v_line_total + tax_amount + shipping_amount,
           updated_at = v_now
     WHERE purchase_order_id = p_purchase_order_id;
END;
$procedure$;
