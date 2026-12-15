CREATE FUNCTION ecomm.receive_goods(p_purchase_order_id bigint, p_purchase_order_item_id bigint, p_received_quantity integer, p_rejected_quantity integer, p_receipt_reference text, p_received_by text, p_received_at timestamp with time zone, p_notes text)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_status character varying(30);
    v_product_id bigint;
    v_ordered_quantity integer;
    v_current_received_quantity integer;
    v_receipt_id bigint;
    v_all_received boolean;
BEGIN
    IF p_received_quantity IS NULL OR p_received_quantity <= 0 THEN
        RAISE EXCEPTION 'Received quantity must be greater than zero';
    END IF;
    IF p_rejected_quantity IS NULL OR p_rejected_quantity < 0 THEN
        RAISE EXCEPTION 'Rejected quantity must be nonnegative';
    END IF;
    IF p_receipt_reference IS NULL OR btrim(p_receipt_reference) = '' THEN
        RAISE EXCEPTION 'Goods receipt reference is required';
    END IF;
    IF p_received_by IS NULL OR btrim(p_received_by) = '' THEN
        RAISE EXCEPTION 'Goods receipt actor is required';
    END IF;
    IF p_received_at IS NULL OR p_received_at > clock_timestamp() THEN
        RAISE EXCEPTION 'Goods receipt time cannot be in the future';
    END IF;

    SELECT purchase_order_status
      INTO v_status
      FROM ecomm.purchase_orders
     WHERE purchase_order_id = p_purchase_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Purchase order ID % was not found',
            p_purchase_order_id;
    END IF;
    IF v_status NOT IN ('APPROVED', 'PARTIALLY_RECEIVED') THEN
        RAISE EXCEPTION 'Purchase order is not open for receipts';
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.goods_receipts
         WHERE receipt_reference = btrim(p_receipt_reference)
    ) THEN
        RAISE EXCEPTION 'Goods receipt reference has already been processed';
    END IF;

    SELECT product_id, ordered_quantity, received_quantity
      INTO v_product_id, v_ordered_quantity, v_current_received_quantity
      FROM ecomm.purchase_order_items
     WHERE purchase_order_item_id = p_purchase_order_item_id
       AND purchase_order_id = p_purchase_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Purchase order item ID % does not belong to purchase order ID %',
            p_purchase_order_item_id, p_purchase_order_id;
    END IF;
    IF v_current_received_quantity + p_received_quantity > v_ordered_quantity THEN
        RAISE EXCEPTION 'Receipt would exceed the ordered quantity';
    END IF;

    v_receipt_id := nextval('ecomm.goods_receipt_seq');
    INSERT INTO ecomm.goods_receipts (
        goods_receipt_id,
        purchase_order_id,
        purchase_order_item_id,
        product_id,
        received_quantity,
        rejected_quantity,
        receipt_reference,
        received_by,
        received_at,
        notes
    )
    VALUES (
        v_receipt_id,
        p_purchase_order_id,
        p_purchase_order_item_id,
        v_product_id,
        p_received_quantity,
        p_rejected_quantity,
        btrim(p_receipt_reference),
        btrim(p_received_by),
        p_received_at,
        NULLIF(btrim(p_notes), '')
    );

    UPDATE ecomm.purchase_order_items
       SET received_quantity = received_quantity + p_received_quantity
     WHERE purchase_order_item_id = p_purchase_order_item_id;

    SELECT NOT EXISTS (
        SELECT 1
          FROM ecomm.purchase_order_items
         WHERE purchase_order_id = p_purchase_order_id
           AND received_quantity < ordered_quantity
    )
      INTO v_all_received;

    UPDATE ecomm.purchase_orders
       SET purchase_order_status = CASE
               WHEN v_all_received THEN 'RECEIVED'
               ELSE 'PARTIALLY_RECEIVED'
           END,
           updated_at = clock_timestamp()
     WHERE purchase_order_id = p_purchase_order_id;

    RETURN v_receipt_id;
END;
$function$;
