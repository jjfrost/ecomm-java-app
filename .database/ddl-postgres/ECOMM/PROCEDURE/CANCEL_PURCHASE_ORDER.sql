CREATE PROCEDURE ecomm.cancel_purchase_order(IN p_purchase_order_id bigint, IN p_reason text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Purchase order cancellation reason is required';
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
    IF v_status NOT IN ('DRAFT', 'SUBMITTED', 'APPROVED') THEN
        RAISE EXCEPTION 'Purchase order cannot be cancelled in state %', v_status;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.goods_receipts
         WHERE purchase_order_id = p_purchase_order_id
    ) THEN
        RAISE EXCEPTION 'Purchase orders with receipts cannot be cancelled';
    END IF;

    UPDATE ecomm.purchase_orders
       SET purchase_order_status = 'CANCELLED',
           updated_at = clock_timestamp()
     WHERE purchase_order_id = p_purchase_order_id;
END;
$procedure$;
