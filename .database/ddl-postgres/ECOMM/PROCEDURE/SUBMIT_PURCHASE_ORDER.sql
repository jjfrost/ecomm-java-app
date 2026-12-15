CREATE PROCEDURE ecomm.submit_purchase_order(IN p_purchase_order_id bigint)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
    SELECT purchase_order_status
      INTO v_status
      FROM ecomm.purchase_orders
     WHERE purchase_order_id = p_purchase_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Purchase order ID % was not found',
            p_purchase_order_id;
    END IF;
    IF v_status <> 'DRAFT' THEN
        RAISE EXCEPTION 'Only draft purchase orders can be submitted';
    END IF;
    IF NOT EXISTS (
        SELECT 1
          FROM ecomm.purchase_order_items
         WHERE purchase_order_id = p_purchase_order_id
    ) THEN
        RAISE EXCEPTION 'Purchase order requires at least one item';
    END IF;

    UPDATE ecomm.purchase_orders
       SET purchase_order_status = 'SUBMITTED',
           updated_at = clock_timestamp()
     WHERE purchase_order_id = p_purchase_order_id;
END;
$procedure$;
