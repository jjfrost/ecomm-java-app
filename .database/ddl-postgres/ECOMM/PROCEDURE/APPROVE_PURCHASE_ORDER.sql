CREATE PROCEDURE ecomm.approve_purchase_order(IN p_purchase_order_id bigint, IN p_approved_by text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_approved_by IS NULL OR btrim(p_approved_by) = '' THEN
        RAISE EXCEPTION 'Purchase order approver is required';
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
    IF v_status <> 'SUBMITTED' THEN
        RAISE EXCEPTION 'Only submitted purchase orders can be approved';
    END IF;

    UPDATE ecomm.purchase_orders
       SET purchase_order_status = 'APPROVED',
           approved_by = btrim(p_approved_by),
           approved_at = v_now,
           updated_at = v_now
     WHERE purchase_order_id = p_purchase_order_id;
END;
$procedure$;
