CREATE PROCEDURE ecomm.close_purchase_order(IN p_purchase_order_id bigint)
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
    IF v_status <> 'RECEIVED' THEN
        RAISE EXCEPTION 'Only fully received purchase orders can be closed';
    END IF;

    UPDATE ecomm.purchase_orders
       SET purchase_order_status = 'CLOSED',
           updated_at = clock_timestamp()
     WHERE purchase_order_id = p_purchase_order_id;
END;
$procedure$;
