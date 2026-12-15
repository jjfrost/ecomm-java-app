--
-- PostgreSQL database dump
--

\restrict 0pOcqifmrsEBcli71go3iMmfvVAgro2QQAkENmySHdFv9PFDesEhfxWjDpPv4UH

-- Dumped from database version 16.15
-- Dumped by pg_dump version 17.12

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: ecomm; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA ecomm;


--
-- Name: add_order_item(bigint, bigint, numeric, numeric); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.add_order_item(IN p_order_id bigint, IN p_product_id bigint, IN p_quantity numeric, IN p_unit_price numeric)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: add_purchase_order_item(bigint, bigint, integer); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.add_purchase_order_item(IN p_purchase_order_id bigint, IN p_supplier_product_id bigint, IN p_quantity integer)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: add_return_item(bigint, bigint, bigint, integer); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.add_return_item(IN p_return_request_id bigint, IN p_order_item_id bigint, IN p_product_id bigint, IN p_quantity integer)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: add_shipment_item(bigint, bigint, bigint, integer); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.add_shipment_item(IN p_shipment_id bigint, IN p_order_item_id bigint, IN p_product_id bigint, IN p_quantity integer)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: adjust_stock(bigint, numeric, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.adjust_stock(IN p_inventory_id bigint, IN p_quantity_delta numeric, IN p_reason text, IN p_performed_by text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_quantity_on_hand numeric;
    v_quantity_reserved numeric;
    v_maximum_stock numeric;
    v_adjusted_quantity numeric;
    v_movement_type character varying(30);
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity_delta IS NULL OR p_quantity_delta = 0 THEN
        RAISE EXCEPTION 'Stock adjustment cannot be zero';
    END IF;
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Stock adjustment reason is required';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Stock adjustment actor is required';
    END IF;

    SELECT quantity_on_hand, quantity_reserved, maximum_stock
      INTO v_quantity_on_hand, v_quantity_reserved, v_maximum_stock
      FROM ecomm.inventory
     WHERE inventory_id = p_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', p_inventory_id;
    END IF;

    v_adjusted_quantity := v_quantity_on_hand + p_quantity_delta;
    IF v_adjusted_quantity < v_quantity_reserved THEN
        RAISE EXCEPTION 'Adjustment would reduce inventory below reserved stock';
    END IF;
    IF v_adjusted_quantity > v_maximum_stock THEN
        RAISE EXCEPTION 'Adjustment would exceed maximum stock';
    END IF;
    v_movement_type := CASE
        WHEN p_quantity_delta > 0 THEN 'ADJUSTMENT_INCREASE'
        ELSE 'ADJUSTMENT_DECREASE'
    END;

    UPDATE ecomm.inventory
       SET quantity_on_hand = v_adjusted_quantity,
           last_updated = v_now
     WHERE inventory_id = p_inventory_id;

    INSERT INTO ecomm.stock_movements (
        movement_id,
        inventory_id,
        movement_type,
        quantity,
        reference_type,
        reference_id,
        reason,
        performed_by,
        created_at
    )
    VALUES (
        nextval('ecomm.stock_movement_seq'),
        p_inventory_id,
        v_movement_type,
        abs(p_quantity_delta),
        'ADJUSTMENT',
        NULL,
        btrim(p_reason),
        btrim(p_performed_by),
        v_now
    );
END;
$$;


--
-- Name: approve_purchase_order(bigint, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.approve_purchase_order(IN p_purchase_order_id bigint, IN p_approved_by text)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: assign_manager(bigint, bigint); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.assign_manager(p_employee_id bigint, p_manager_id bigint) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_updated bigint;
BEGIN
    IF p_employee_id = p_manager_id THEN
        RAISE EXCEPTION 'An employee cannot be their own manager';
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM ecomm.employees
         WHERE employee_id = p_employee_id
    ) THEN
        RAISE EXCEPTION 'Employee ID % was not found', p_employee_id;
    END IF;

    IF p_manager_id IS NOT NULL
       AND NOT EXISTS (
            SELECT 1
              FROM ecomm.employees
             WHERE employee_id = p_manager_id
       ) THEN
        RAISE EXCEPTION 'Manager ID % was not found', p_manager_id;
    END IF;

    UPDATE ecomm.employees
       SET manager_id = p_manager_id
     WHERE employee_id = p_employee_id;

    GET DIAGNOSTICS v_updated = ROW_COUNT;
    RETURN v_updated;
END;
$$;


--
-- Name: assign_manager(bigint, bigint, timestamp without time zone, character varying, character, bytea); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.assign_manager(p_employee_id bigint, p_manager_id bigint, p_effective_date timestamp without time zone, p_notes character varying, p_force_flag character, p_correlation_id bytea) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_emp_count INTEGER;
    v_mgr_count INTEGER;
    v_current_mgr BIGINT;
    v_status BIGINT;
BEGIN
    v_status := 0;

    -- Validate employee exists
    SELECT COUNT(*) INTO v_emp_count
      FROM ecomm.employees2
     WHERE employee_id = p_employee_id;

    IF v_emp_count = 0 THEN
        RAISE EXCEPTION 'Employee ID % not found.', p_employee_id;
    END IF;

    -- Validate manager exists
    SELECT COUNT(*) INTO v_mgr_count
      FROM ecomm.employees2
     WHERE employee_id = p_manager_id;

    IF v_mgr_count = 0 THEN
        RAISE EXCEPTION 'Manager ID % not found.', p_manager_id;
    END IF;

    -- Prevent self-assignment
    IF p_employee_id = p_manager_id THEN
        RAISE EXCEPTION 'An employee cannot be their own manager.';
    END IF;

    -- Check if already assigned (skip unless forced)
    SELECT manager_id INTO v_current_mgr
      FROM ecomm.employees2
     WHERE employee_id = p_employee_id;

    IF v_current_mgr = p_manager_id AND COALESCE(p_force_flag, 'N') <> 'Y' THEN
        RETURN -1;
    END IF;

    -- Apply the assignment with an effective date
    UPDATE ecomm.employees2
       SET manager_id = p_manager_id
     WHERE employee_id = p_employee_id
       AND (p_effective_date IS NULL OR p_effective_date <= CURRENT_TIMESTAMP);

    v_status := ROW_COUNT;
    RETURN v_status;
END;
$$;


--
-- Name: assign_tracking(bigint, text, timestamp with time zone); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.assign_tracking(IN p_shipment_id bigint, IN p_tracking_number text, IN p_estimated_delivery_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
    v_existing_tracking_number character varying(100);
BEGIN
    IF p_tracking_number IS NULL OR btrim(p_tracking_number) = '' THEN
        RAISE EXCEPTION 'Tracking number is required';
    END IF;
    IF p_estimated_delivery_at IS NOT NULL
       AND p_estimated_delivery_at <= clock_timestamp() THEN
        RAISE EXCEPTION 'Estimated delivery time must be in the future';
    END IF;

    SELECT shipment_status, tracking_number
      INTO v_status, v_existing_tracking_number
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status NOT IN ('PENDING', 'READY') THEN
        RAISE EXCEPTION 'Tracking cannot be assigned in shipment state %', v_status;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.shipments
         WHERE tracking_number = btrim(p_tracking_number)
           AND shipment_id <> p_shipment_id
    ) THEN
        RAISE EXCEPTION 'Tracking number % is already assigned',
            p_tracking_number;
    END IF;

    UPDATE ecomm.shipments
       SET tracking_number = btrim(p_tracking_number),
           estimated_delivery_at = p_estimated_delivery_at,
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$$;


--
-- Name: authorize_return(bigint, text, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.authorize_return(IN p_return_request_id bigint, IN p_approved text, IN p_reviewed_by text, IN p_review_notes text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
    v_approved text := upper(btrim(p_approved));
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_approved IS NULL OR v_approved NOT IN ('Y', 'N') THEN
        RAISE EXCEPTION 'Return approval flag must be Y or N';
    END IF;
    IF p_reviewed_by IS NULL OR btrim(p_reviewed_by) = '' THEN
        RAISE EXCEPTION 'Return reviewer is required';
    END IF;
    IF p_review_notes IS NULL OR btrim(p_review_notes) = '' THEN
        RAISE EXCEPTION 'Return review notes are required';
    END IF;

    SELECT return_status
      INTO v_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_status <> 'REQUESTED' THEN
        RAISE EXCEPTION 'Only requested returns can be authorized';
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = CASE
               WHEN v_approved = 'Y' THEN 'AUTHORIZED'
               ELSE 'REJECTED'
           END,
           authorization_code = CASE
               WHEN v_approved = 'Y'
                   THEN 'RMA-' || lpad(p_return_request_id::text, 12, '0')
               ELSE NULL
           END,
           authorized_at = CASE
               WHEN v_approved = 'Y' THEN v_now
               ELSE NULL
           END,
           completed_at = CASE
               WHEN v_approved = 'N' THEN v_now
               ELSE NULL
           END
     WHERE return_request_id = p_return_request_id;
END;
$$;


--
-- Name: calculate_tier(bigint); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.calculate_tier(p_points_balance bigint) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    AS $$
BEGIN
    IF p_points_balance < 0 THEN
        -- Oracle raised ORA-20520 through RAISE_APPLICATION_ERROR.
        RAISE EXCEPTION 'Points balance must be nonnegative'
            USING ERRCODE = 'P0001', HINT = 'ORA-20520';
    END IF;
    RETURN CASE
        WHEN p_points_balance >= 10000 THEN 'PLATINUM'
        WHEN p_points_balance >= 5000 THEN 'GOLD'
        WHEN p_points_balance >= 1000 THEN 'SILVER'
        ELSE 'BRONZE'
    END;
END;
$$;


--
-- Name: cancel_order(bigint, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.cancel_order(IN p_order_id bigint, IN p_reason text, IN p_changed_by text)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Order cancellation reason is required';
    END IF;

    CALL ecomm.update_status(
        p_order_id,
        'CANCELLED',
        p_changed_by,
        p_reason
    );
END;
$$;


--
-- Name: cancel_purchase_order(bigint, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.cancel_purchase_order(IN p_purchase_order_id bigint, IN p_reason text)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: cancel_return(bigint, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.cancel_return(IN p_return_request_id bigint, IN p_reason text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Return cancellation reason is required';
    END IF;

    SELECT return_status
      INTO v_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_status NOT IN ('REQUESTED', 'AUTHORIZED') THEN
        RAISE EXCEPTION 'Return cannot be cancelled in state %', v_status;
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = 'CANCELLED',
           completed_at = clock_timestamp()
     WHERE return_request_id = p_return_request_id;
END;
$$;


--
-- Name: cancel_shipment(bigint, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.cancel_shipment(IN p_shipment_id bigint, IN p_reason text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Shipment cancellation reason is required';
    END IF;

    SELECT shipment_status
      INTO v_status
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status NOT IN ('PENDING', 'READY') THEN
        RAISE EXCEPTION 'Shipment cannot be cancelled in state %', v_status;
    END IF;

    UPDATE ecomm.shipments
       SET shipment_status = 'CANCELLED',
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$$;


--
-- Name: close_purchase_order(bigint); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.close_purchase_order(IN p_purchase_order_id bigint)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: complete_return(bigint); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.complete_return(IN p_return_request_id bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
BEGIN
    SELECT return_status
      INTO v_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_status NOT IN ('RECEIVED', 'INSPECTED') THEN
        RAISE EXCEPTION 'Return cannot be completed in state %', v_status;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.return_items
         WHERE return_request_id = p_return_request_id
           AND disposition = 'PENDING'
    ) THEN
        RAISE EXCEPTION 'Every return item requires a disposition';
    END IF;
    IF NOT EXISTS (
        SELECT 1
          FROM ecomm.return_items
         WHERE return_request_id = p_return_request_id
    ) THEN
        RAISE EXCEPTION 'Return request requires at least one item';
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = 'COMPLETED',
           completed_at = clock_timestamp()
     WHERE return_request_id = p_return_request_id;
END;
$$;


--
-- Name: create_purchase_order(bigint, bigint, date, numeric, numeric, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.create_purchase_order(p_supplier_id bigint, p_warehouse_id bigint, p_expected_date date, p_tax_amount numeric, p_shipping_amount numeric, p_created_by text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_purchase_order_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_expected_date IS NULL OR p_expected_date < current_date THEN
        RAISE EXCEPTION 'Expected delivery date cannot be in the past';
    END IF;
    IF p_tax_amount IS NULL OR p_tax_amount < 0 THEN
        RAISE EXCEPTION 'Purchase order tax amount must be nonnegative';
    END IF;
    IF p_shipping_amount IS NULL OR p_shipping_amount < 0 THEN
        RAISE EXCEPTION 'Purchase order shipping amount must be nonnegative';
    END IF;
    IF p_created_by IS NULL OR btrim(p_created_by) = '' THEN
        RAISE EXCEPTION 'Purchase order creator is required';
    END IF;

    PERFORM 1
      FROM ecomm.suppliers
     WHERE supplier_id = p_supplier_id
       AND supplier_status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active supplier ID % was not found', p_supplier_id;
    END IF;

    PERFORM 1
      FROM ecomm.warehouses
     WHERE warehouse_id = p_warehouse_id
       AND status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active warehouse ID % was not found', p_warehouse_id;
    END IF;

    v_purchase_order_id := nextval('ecomm.purchase_order_seq');
    INSERT INTO ecomm.purchase_orders (
        purchase_order_id,
        po_number,
        supplier_id,
        warehouse_id,
        purchase_order_status,
        order_date,
        expected_date,
        subtotal,
        tax_amount,
        shipping_amount,
        total_amount,
        created_by,
        approved_by,
        approved_at,
        created_at,
        updated_at
    )
    VALUES (
        v_purchase_order_id,
        'PO-' || to_char(current_date, 'YYYYMMDD')
            || '-' || lpad(v_purchase_order_id::text, 10, '0'),
        p_supplier_id,
        p_warehouse_id,
        'DRAFT',
        current_date,
        p_expected_date,
        0,
        round(p_tax_amount, 2),
        round(p_shipping_amount, 2),
        round(p_tax_amount + p_shipping_amount, 2),
        btrim(p_created_by),
        NULL,
        NULL,
        v_now,
        v_now
    );

    RETURN v_purchase_order_id;
END;
$$;


--
-- Name: create_return(bigint, bigint, text, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.create_return(p_order_id bigint, p_customer_id bigint, p_return_reason text, p_customer_notes text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_customer_id bigint;
    v_order_status character varying(20);
    v_return_reason character varying(40) := upper(btrim(p_return_reason));
    v_return_request_id bigint;
BEGIN
    IF v_return_reason IS NULL OR v_return_reason NOT IN (
        'DAMAGED',
        'DEFECTIVE',
        'WRONG_ITEM',
        'NOT_AS_DESCRIBED',
        'NO_LONGER_NEEDED',
        'OTHER'
    ) THEN
        RAISE EXCEPTION 'Unsupported return reason %', p_return_reason;
    END IF;

    SELECT customer_id, status
      INTO v_order_customer_id, v_order_status
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Order ID % does not belong to customer ID %',
            p_order_id, p_customer_id;
    END IF;
    IF v_order_status <> 'DELIVERED' THEN
        RAISE EXCEPTION 'Only delivered orders can be returned';
    END IF;

    v_return_request_id := nextval('ecomm.return_request_seq');
    INSERT INTO ecomm.return_requests (
        return_request_id,
        order_id,
        customer_id,
        return_reason,
        return_status,
        authorization_code,
        customer_notes,
        requested_at,
        authorized_at,
        received_at,
        completed_at
    )
    VALUES (
        v_return_request_id,
        p_order_id,
        p_customer_id,
        v_return_reason,
        'REQUESTED',
        NULL,
        NULLIF(btrim(p_customer_notes), ''),
        clock_timestamp(),
        NULL,
        NULL,
        NULL
    );

    RETURN v_return_request_id;
END;
$$;


--
-- Name: create_shipment(bigint, bigint, text, text, text, timestamp with time zone); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.create_shipment(p_order_id bigint, p_warehouse_id bigint, p_carrier_code text, p_service_level text, p_tracking_number text, p_estimated_delivery_at timestamp with time zone) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_status character varying(20);
    v_shipment_id bigint;
    v_tracking_number text := NULLIF(btrim(p_tracking_number), '');
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_carrier_code IS NULL OR btrim(p_carrier_code) = '' THEN
        RAISE EXCEPTION 'Shipment carrier code is required';
    END IF;
    IF p_service_level IS NULL OR btrim(p_service_level) = '' THEN
        RAISE EXCEPTION 'Shipment service level is required';
    END IF;
    IF p_estimated_delivery_at IS NOT NULL
       AND p_estimated_delivery_at <= v_now THEN
        RAISE EXCEPTION 'Estimated delivery time must be in the future';
    END IF;

    SELECT status
      INTO v_order_status
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_status NOT IN ('CONFIRMED', 'PROCESSING') THEN
        RAISE EXCEPTION 'Order ID % is not ready for fulfillment', p_order_id;
    END IF;

    PERFORM 1
      FROM ecomm.warehouses
     WHERE warehouse_id = p_warehouse_id
       AND status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active warehouse ID % was not found', p_warehouse_id;
    END IF;
    IF v_tracking_number IS NOT NULL
       AND EXISTS (
            SELECT 1
              FROM ecomm.shipments
             WHERE tracking_number = v_tracking_number
       ) THEN
        RAISE EXCEPTION 'Tracking number % is already assigned',
            v_tracking_number;
    END IF;

    v_shipment_id := nextval('ecomm.shipment_seq');
    INSERT INTO ecomm.shipments (
        shipment_id,
        order_id,
        warehouse_id,
        carrier_code,
        service_level,
        tracking_number,
        shipment_status,
        shipped_at,
        estimated_delivery_at,
        delivered_at,
        created_at,
        updated_at
    )
    VALUES (
        v_shipment_id,
        p_order_id,
        p_warehouse_id,
        btrim(p_carrier_code),
        btrim(p_service_level),
        v_tracking_number,
        'PENDING',
        NULL,
        p_estimated_delivery_at,
        NULL,
        v_now,
        v_now
    );

    RETURN v_shipment_id;
END;
$$;


--
-- Name: dispatch_shipment(bigint, timestamp with time zone); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.dispatch_shipment(IN p_shipment_id bigint, IN p_shipped_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_shipped_at IS NULL
       OR p_shipped_at > clock_timestamp() + interval '5 minutes' THEN
        RAISE EXCEPTION 'Shipment dispatch time is invalid';
    END IF;

    SELECT shipment_status
      INTO v_status
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status <> 'READY' THEN
        RAISE EXCEPTION 'Only ready shipments can be dispatched';
    END IF;

    UPDATE ecomm.shipments
       SET shipment_status = 'SHIPPED',
           shipped_at = p_shipped_at,
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$$;


--
-- Name: get_effective_price(bigint, numeric, bigint, text, timestamp with time zone); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.get_effective_price(p_product_id bigint, p_quantity numeric, p_customer_id bigint, p_coupon_code text, p_as_of timestamp with time zone) RETURNS numeric
    LANGUAGE plpgsql
    AS $_$
DECLARE
    v_as_of timestamp with time zone := COALESCE(p_as_of, clock_timestamp());
    v_coupon_code text := NULLIF(upper(btrim(p_coupon_code)), '');
    v_base_price numeric;
    v_subtotal numeric;
    v_promotion record;
    v_rule record;
    v_rule_matches boolean;
    v_all_rules_match boolean;
    v_numeric_value numeric;
    v_first_order boolean;
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Pricing quantity must be greater than zero';
    END IF;

    SELECT item.price
      INTO v_base_price
      FROM ecomm.price_list_items item
      JOIN ecomm.price_lists price_list
        ON price_list.price_list_id = item.price_list_id
     WHERE item.product_id = p_product_id
       AND item.minimum_quantity <= p_quantity
       AND item.valid_from <= v_as_of
       AND (item.valid_to IS NULL OR item.valid_to > v_as_of)
       AND price_list.is_active = 'Y'
       AND price_list.valid_from <= v_as_of
       AND (price_list.valid_to IS NULL OR price_list.valid_to > v_as_of)
     ORDER BY price_list.priority DESC,
              item.minimum_quantity DESC,
              item.price_list_item_id
     LIMIT 1;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No effective price was found for product ID %',
            p_product_id;
    END IF;

    v_subtotal := v_base_price * p_quantity;

    FOR v_promotion IN
        SELECT promotion.promotion_id,
               promotion.discount_type,
               promotion.discount_value,
               promotion.priority
          FROM ecomm.promotions promotion
         WHERE promotion.is_active = 'Y'
           AND promotion.valid_from <= v_as_of
           AND promotion.valid_to > v_as_of
           AND (
                promotion.usage_limit IS NULL
                OR promotion.usage_count < promotion.usage_limit
           )
           AND (
                (
                    v_coupon_code IS NULL
                    AND NOT EXISTS (
                        SELECT 1
                          FROM ecomm.coupons coupon
                         WHERE coupon.promotion_id = promotion.promotion_id
                    )
                )
                OR (
                    v_coupon_code IS NOT NULL
                    AND EXISTS (
                        SELECT 1
                          FROM ecomm.coupons coupon
                         WHERE coupon.promotion_id = promotion.promotion_id
                           AND upper(coupon.code) = v_coupon_code
                           AND coupon.is_active = 'Y'
                           AND coupon.valid_from <= v_as_of
                           AND coupon.valid_to > v_as_of
                           AND (
                                coupon.usage_limit IS NULL
                                OR coupon.usage_count < coupon.usage_limit
                           )
                    )
                )
           )
         ORDER BY promotion.priority DESC, promotion.promotion_id
    LOOP
        v_all_rules_match := true;

        FOR v_rule IN
            SELECT rule_type, rule_operator, rule_value
              FROM ecomm.promotion_rules
             WHERE promotion_id = v_promotion.promotion_id
             ORDER BY promotion_rule_id
        LOOP
            v_rule_matches := false;

            IF v_rule.rule_type IN ('MINIMUM_SUBTOTAL', 'MINIMUM_QUANTITY') THEN
                IF btrim(v_rule.rule_value)
                   ~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$' THEN
                    v_numeric_value := btrim(v_rule.rule_value)::numeric;
                    v_rule_matches := CASE v_rule.rule_operator
                        WHEN 'EQUALS' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal = v_numeric_value
                                ELSE p_quantity = v_numeric_value
                            END
                        WHEN 'NOT_EQUALS' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal <> v_numeric_value
                                ELSE p_quantity <> v_numeric_value
                            END
                        WHEN 'GREATER_THAN' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal > v_numeric_value
                                ELSE p_quantity > v_numeric_value
                            END
                        WHEN 'GREATER_THAN_OR_EQUAL' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal >= v_numeric_value
                                ELSE p_quantity >= v_numeric_value
                            END
                        WHEN 'LESS_THAN' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN v_subtotal < v_numeric_value
                                ELSE p_quantity < v_numeric_value
                            END
                        WHEN 'IN' THEN
                            CASE v_rule.rule_type
                                WHEN 'MINIMUM_SUBTOTAL' THEN
                                    v_subtotal::text = ANY (
                                        regexp_split_to_array(
                                            regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g'),
                                            ','
                                        )
                                    )
                                ELSE
                                    p_quantity::text = ANY (
                                        regexp_split_to_array(
                                            regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g'),
                                            ','
                                        )
                                    )
                            END
                        ELSE false
                    END;
                END IF;
            ELSIF v_rule.rule_type = 'PRODUCT' THEN
                v_rule_matches := CASE v_rule.rule_operator
                    WHEN 'EQUALS' THEN p_product_id::text = btrim(v_rule.rule_value)
                    WHEN 'NOT_EQUALS' THEN p_product_id::text <> btrim(v_rule.rule_value)
                    WHEN 'IN' THEN
                        p_product_id::text = ANY (
                            regexp_split_to_array(
                                regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g'),
                                ','
                            )
                        )
                    ELSE false
                END;
            ELSIF v_rule.rule_type = 'FIRST_ORDER' THEN
                v_first_order := p_customer_id IS NOT NULL
                    AND NOT EXISTS (
                        SELECT 1
                          FROM ecomm.orders
                         WHERE customer_id = p_customer_id
                    );
                v_rule_matches := CASE v_rule.rule_operator
                    WHEN 'EQUALS' THEN
                        v_first_order = (
                            upper(btrim(v_rule.rule_value)) IN ('Y', 'YES', 'TRUE', '1')
                        )
                    WHEN 'NOT_EQUALS' THEN
                        v_first_order <> (
                            upper(btrim(v_rule.rule_value)) IN ('Y', 'YES', 'TRUE', '1')
                        )
                    ELSE false
                END;
            END IF;

            IF NOT v_rule_matches THEN
                v_all_rules_match := false;
                EXIT;
            END IF;
        END LOOP;

        IF v_all_rules_match THEN
            IF v_promotion.discount_type = 'PERCENTAGE' THEN
                RETURN round(
                    greatest(
                        0,
                        v_base_price
                            - (v_base_price * v_promotion.discount_value / 100)
                    ),
                    2
                );
            END IF;

            RETURN round(
                greatest(0, v_base_price - v_promotion.discount_value),
                2
            );
        END IF;
    END LOOP;

    RETURN round(v_base_price, 2);
END;
$_$;


--
-- Name: migration_missing_customer_lifetime_value_v(); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.migration_missing_customer_lifetime_value_v() RETURNS TABLE(customer_id bigint, customer_name text, email text, order_count bigint, total_spent numeric, average_order_value numeric, first_order_at timestamp with time zone, last_order_at timestamp with time zone, lifetime_value_tier text)
    LANGUAGE sql STABLE
    AS $$
    SELECT v.customer_id, v.customer_name, v.email, v.order_count, v.total_spent,
           v.average_order_value, v.first_order_at, v.last_order_at, v.lifetime_value_tier
      FROM ecomm.customer_lifetime_value_v v
$$;


--
-- Name: migration_missing_product_sales_mv(); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.migration_missing_product_sales_mv() RETURNS TABLE(product_id bigint, product_name text, category_id bigint, units_sold bigint, order_count bigint, gross_revenue numeric, net_revenue numeric, average_unit_price numeric, last_sold_at timestamp with time zone)
    LANGUAGE sql STABLE
    AS $$
    SELECT v.product_id, v.product_name, v.category_id, v.units_sold, v.order_count,
           v.gross_revenue, v.net_revenue, v.average_unit_price, v.last_sold_at
      FROM ecomm.product_sales_mv v
$$;


--
-- Name: promote_employee(bigint, numeric); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.promote_employee(p_employee_id bigint, p_raise_pct numeric) RETURNS numeric
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_new_salary numeric(8, 2);
BEGIN
    IF p_raise_pct IS NULL OR p_raise_pct <= 0 OR p_raise_pct > 100 THEN
        RAISE EXCEPTION 'Raise percentage must be between 0 and 100';
    END IF;

    UPDATE ecomm.employees
       SET salary = salary + (salary * p_raise_pct / 100)
     WHERE employee_id = p_employee_id
     RETURNING salary
          INTO v_new_salary;

    IF v_new_salary IS NULL THEN
        RAISE EXCEPTION 'Employee ID % was not found or has no salary', p_employee_id;
    END IF;

    RETURN v_new_salary;
END;
$$;


--
-- Name: promote_employee(bigint, double precision, character varying, timestamp without time zone, numeric, text, integer, timestamp with time zone, real); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.promote_employee(p_employee_id bigint, p_raise_pct double precision, p_new_job_id character varying, p_effective_date timestamp without time zone, p_bonus_amount numeric, p_justification text, p_approved_by integer, p_review_ts timestamp with time zone, p_priority_score real) RETURNS numeric
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_emp_count INTEGER;
    v_curr_salary NUMERIC(8,2);
    v_raise_amount DOUBLE PRECISION;
    v_justif_len INTEGER;
    v_new_salary NUMERIC;
BEGIN
    v_new_salary := 0;

    -- Validate employee exists
    SELECT COUNT(*) INTO v_emp_count
      FROM ecomm.employees2
     WHERE employee_id = p_employee_id;

    IF v_emp_count = 0 THEN
        RAISE EXCEPTION 'Employee ID % not found.', p_employee_id;
    END IF;

    -- Validate raise percentage is positive and reasonable
    IF p_raise_pct IS NULL OR p_raise_pct <= 0 THEN
        RAISE EXCEPTION 'Raise percentage must be greater than zero.';
    END IF;

    IF p_raise_pct > 100 THEN
        RAISE EXCEPTION 'Raise percentage cannot exceed 100%%.';
    END IF;

    -- Validate approver exists
    IF p_approved_by IS NOT NULL THEN
        SELECT COUNT(*) INTO v_emp_count
          FROM ecomm.employees2
         WHERE employee_id = p_approved_by;

        IF v_emp_count = 0 THEN
            RAISE EXCEPTION 'Approver ID % not found.', p_approved_by;
        END IF;
    END IF;

    -- Require justification for large raises
    IF p_raise_pct > 25 THEN
        v_justif_len := COALESCE(length(p_justification), 0);
        IF v_justif_len < 10 THEN
            RAISE EXCEPTION 'Justification required for raises above 25%%.';
        END IF;
    END IF;

    -- Get current salary
    SELECT salary INTO v_curr_salary
      FROM ecomm.employees2
     WHERE employee_id = p_employee_id;

    -- Compute raise with BINARY_DOUBLE arithmetic
    v_raise_amount := v_curr_salary * (p_raise_pct / 100);
    v_new_salary := v_curr_salary + v_raise_amount + COALESCE(p_bonus_amount, 0);

    -- Apply promotion
    UPDATE ecomm.employees2
       SET salary = v_new_salary,
           job_id = COALESCE(p_new_job_id, job_id)
     WHERE employee_id = p_employee_id
       AND (p_effective_date IS NULL OR p_effective_date <= CURRENT_TIMESTAMP);

    RETURN v_new_salary;
END;
$$;


--
-- Name: queue_fraud_review(bigint, bigint, bigint, numeric, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.queue_fraud_review(p_payment_id bigint, p_order_id bigint, p_customer_id bigint, p_risk_score numeric, p_risk_reason text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_order_id bigint;
    v_payment_customer_id bigint;
    v_payment_status character varying(30);
    v_review_id bigint;
BEGIN
    IF p_risk_score IS NULL OR p_risk_score < 0 OR p_risk_score > 100 THEN
        RAISE EXCEPTION 'Fraud risk score must be between zero and one hundred';
    END IF;
    IF p_risk_reason IS NULL OR btrim(p_risk_reason) = '' THEN
        RAISE EXCEPTION 'Fraud risk reason is required';
    END IF;

    SELECT order_id, customer_id, payment_status
      INTO v_payment_order_id, v_payment_customer_id, v_payment_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;
    IF v_payment_order_id <> p_order_id
       OR v_payment_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Payment ownership does not match the supplied order and customer';
    END IF;
    IF v_payment_status NOT IN ('PENDING', 'AUTHORIZED') THEN
        RAISE EXCEPTION 'Payment ID % cannot be queued for fraud review',
            p_payment_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.fraud_review_queue
         WHERE payment_id = p_payment_id
           AND review_status IN ('PENDING', 'IN_REVIEW')
    ) THEN
        RAISE EXCEPTION 'Payment ID % already has an open fraud review',
            p_payment_id;
    END IF;

    v_review_id := nextval('ecomm.fraud_review_seq');
    INSERT INTO ecomm.fraud_review_queue (
        fraud_review_id,
        payment_id,
        order_id,
        customer_id,
        risk_score,
        risk_reason,
        review_status,
        queued_at,
        reviewed_at,
        reviewed_by,
        review_notes
    )
    VALUES (
        v_review_id,
        p_payment_id,
        p_order_id,
        p_customer_id,
        p_risk_score,
        btrim(p_risk_reason),
        'PENDING',
        clock_timestamp(),
        NULL,
        NULL,
        NULL
    );

    RETURN v_review_id;
END;
$$;


--
-- Name: ready_shipment(bigint); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.ready_shipment(IN p_shipment_id bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
    v_tracking_number character varying(100);
BEGIN
    SELECT shipment_status, tracking_number
      INTO v_status, v_tracking_number
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status <> 'PENDING' THEN
        RAISE EXCEPTION 'Only pending shipments can be marked ready';
    END IF;
    IF v_tracking_number IS NULL OR btrim(v_tracking_number) = '' THEN
        RAISE EXCEPTION 'Shipment requires a tracking number';
    END IF;
    IF NOT EXISTS (
        SELECT 1
          FROM ecomm.shipment_items
         WHERE shipment_id = p_shipment_id
    ) THEN
        RAISE EXCEPTION 'Shipment requires at least one item';
    END IF;

    UPDATE ecomm.shipments
       SET shipment_status = 'READY',
           updated_at = clock_timestamp()
     WHERE shipment_id = p_shipment_id;
END;
$$;


--
-- Name: receive_goods(bigint, bigint, integer, integer, text, text, timestamp with time zone, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.receive_goods(p_purchase_order_id bigint, p_purchase_order_item_id bigint, p_received_quantity integer, p_rejected_quantity integer, p_receipt_reference text, p_received_by text, p_received_at timestamp with time zone, p_notes text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: receive_return(bigint, timestamp with time zone, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.receive_return(IN p_return_request_id bigint, IN p_received_at timestamp with time zone, IN p_received_by text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
BEGIN
    IF p_received_at IS NULL OR p_received_at > clock_timestamp() THEN
        RAISE EXCEPTION 'Return receipt time cannot be in the future';
    END IF;
    IF p_received_by IS NULL OR btrim(p_received_by) = '' THEN
        RAISE EXCEPTION 'Return receipt actor is required';
    END IF;

    SELECT return_status
      INTO v_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_status NOT IN ('AUTHORIZED', 'IN_TRANSIT') THEN
        RAISE EXCEPTION 'Return cannot be received in state %', v_status;
    END IF;

    UPDATE ecomm.return_requests
       SET return_status = 'RECEIVED',
           received_at = p_received_at
     WHERE return_request_id = p_return_request_id;
END;
$$;


--
-- Name: receive_stock(bigint, numeric, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.receive_stock(IN p_inventory_id bigint, IN p_quantity numeric, IN p_reference text, IN p_performed_by text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_quantity_on_hand numeric;
    v_maximum_stock numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Receipt quantity must be greater than zero';
    END IF;
    IF p_reference IS NULL OR btrim(p_reference) = '' THEN
        RAISE EXCEPTION 'Receipt reference is required';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Receipt actor is required';
    END IF;

    SELECT quantity_on_hand, maximum_stock
      INTO v_quantity_on_hand, v_maximum_stock
      FROM ecomm.inventory
     WHERE inventory_id = p_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', p_inventory_id;
    END IF;
    IF v_quantity_on_hand + p_quantity > v_maximum_stock THEN
        RAISE EXCEPTION 'Receipt would exceed maximum stock for inventory ID %',
            p_inventory_id;
    END IF;

    UPDATE ecomm.inventory
       SET quantity_on_hand = quantity_on_hand + p_quantity,
           last_updated = v_now
     WHERE inventory_id = p_inventory_id;

    INSERT INTO ecomm.stock_movements (
        movement_id,
        inventory_id,
        movement_type,
        quantity,
        reference_type,
        reference_id,
        reason,
        performed_by,
        created_at
    )
    VALUES (
        nextval('ecomm.stock_movement_seq'),
        p_inventory_id,
        'RECEIPT',
        p_quantity,
        'RECEIPT',
        NULL,
        btrim(p_reference),
        btrim(p_performed_by),
        v_now
    );
END;
$$;


--
-- Name: record_carrier_event(bigint, text, text, text, timestamp with time zone); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.record_carrier_event(p_shipment_id bigint, p_event_code text, p_event_description text, p_event_location text, p_event_time timestamp with time zone) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
    v_tracking_number character varying(100);
    v_latest_event_time timestamp with time zone;
    v_event_code character varying(40) := upper(btrim(p_event_code));
    v_event_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_event_code IS NULL OR v_event_code NOT IN (
        'LABEL_CREATED',
        'PICKED_UP',
        'IN_TRANSIT',
        'OUT_FOR_DELIVERY',
        'DELIVERED',
        'DELIVERY_EXCEPTION',
        'RETURNED_TO_SENDER'
    ) THEN
        RAISE EXCEPTION 'Unsupported carrier event %', p_event_code;
    END IF;
    IF p_event_description IS NULL OR btrim(p_event_description) = '' THEN
        RAISE EXCEPTION 'Carrier event description is required';
    END IF;
    IF p_event_time IS NULL OR p_event_time > v_now + interval '5 minutes' THEN
        RAISE EXCEPTION 'Carrier event time is invalid';
    END IF;

    SELECT shipment_status, tracking_number
      INTO v_status, v_tracking_number
      FROM ecomm.shipments
     WHERE shipment_id = p_shipment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Shipment ID % was not found', p_shipment_id;
    END IF;
    IF v_status IN ('DELIVERED', 'CANCELLED') THEN
        RAISE EXCEPTION 'Carrier events cannot be added to a terminal shipment';
    END IF;
    IF v_tracking_number IS NULL OR btrim(v_tracking_number) = '' THEN
        RAISE EXCEPTION 'Carrier events require a tracking number';
    END IF;
    IF v_event_code <> 'LABEL_CREATED'
       AND v_status NOT IN ('SHIPPED', 'IN_TRANSIT', 'EXCEPTION') THEN
        RAISE EXCEPTION 'Movement events require a dispatched shipment';
    END IF;

    SELECT max(event_time)
      INTO v_latest_event_time
      FROM ecomm.carrier_events
     WHERE shipment_id = p_shipment_id;
    IF v_latest_event_time IS NOT NULL
       AND p_event_time < v_latest_event_time THEN
        RAISE EXCEPTION 'Carrier event time precedes the latest event';
    END IF;

    v_event_id := nextval('ecomm.carrier_event_seq');
    INSERT INTO ecomm.carrier_events (
        carrier_event_id,
        shipment_id,
        event_code,
        event_description,
        event_location,
        event_time,
        received_at
    )
    VALUES (
        v_event_id,
        p_shipment_id,
        v_event_code,
        btrim(p_event_description),
        NULLIF(btrim(p_event_location), ''),
        p_event_time,
        v_now
    );

    UPDATE ecomm.shipments
       SET shipment_status = CASE v_event_code
               WHEN 'PICKED_UP' THEN 'IN_TRANSIT'
               WHEN 'IN_TRANSIT' THEN 'IN_TRANSIT'
               WHEN 'OUT_FOR_DELIVERY' THEN 'IN_TRANSIT'
               WHEN 'DELIVERED' THEN 'DELIVERED'
               WHEN 'DELIVERY_EXCEPTION' THEN 'EXCEPTION'
               WHEN 'RETURNED_TO_SENDER' THEN 'EXCEPTION'
               ELSE shipment_status
           END,
           delivered_at = CASE
               WHEN v_event_code = 'DELIVERED' THEN p_event_time
               ELSE delivered_at
           END,
           updated_at = v_now
     WHERE shipment_id = p_shipment_id;

    RETURN v_event_id;
END;
$$;


--
-- Name: record_payment(bigint, bigint, text, numeric, timestamp with time zone, text, text, text, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.record_payment(p_order_id bigint, p_customer_id bigint, p_payment_method text, p_amount numeric, p_paid_at timestamp with time zone, p_confirmation text, p_processor_transaction_id text, p_payment_status text, p_failure_reason text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id bigint;
    v_order_customer_id bigint;
    v_payment_method character varying(30) := upper(btrim(p_payment_method));
    v_payment_status character varying(30) := upper(btrim(p_payment_status));
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Payment amount must be greater than zero';
    END IF;
    IF p_processor_transaction_id IS NULL
       OR btrim(p_processor_transaction_id) = '' THEN
        RAISE EXCEPTION 'Processor transaction identifier is required';
    END IF;
    IF v_payment_method IS NULL OR v_payment_method NOT IN (
        'CARD',
        'DIGITAL_WALLET',
        'BANK_TRANSFER',
        'GIFT_CARD',
        'CASH_ON_DELIVERY'
    ) THEN
        RAISE EXCEPTION 'Unsupported payment method %', p_payment_method;
    END IF;
    IF v_payment_status IS NULL OR v_payment_status NOT IN (
        'PENDING',
        'AUTHORIZED',
        'CAPTURED',
        'SETTLED',
        'FAILED'
    ) THEN
        RAISE EXCEPTION 'Unsupported initial payment status %', p_payment_status;
    END IF;
    IF v_payment_status = 'FAILED'
       AND (p_failure_reason IS NULL OR btrim(p_failure_reason) = '') THEN
        RAISE EXCEPTION 'Failed payments require a failure reason';
    END IF;
    IF v_payment_status <> 'FAILED'
       AND p_failure_reason IS NOT NULL
       AND btrim(p_failure_reason) <> '' THEN
        RAISE EXCEPTION 'Failure reason is only valid for failed payments';
    END IF;
    IF v_payment_status IN ('CAPTURED', 'SETTLED')
       AND p_paid_at IS NULL THEN
        RAISE EXCEPTION 'Captured or settled payments require a payment time';
    END IF;

    SELECT customer_id
      INTO v_order_customer_id
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;
    IF v_order_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Order ID % does not belong to customer ID %',
            p_order_id, p_customer_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.payments
         WHERE processor_transaction_id = btrim(p_processor_transaction_id)
    ) THEN
        RAISE EXCEPTION 'Processor transaction % has already been recorded',
            p_processor_transaction_id;
    END IF;

    v_payment_id := nextval('ecomm.payment_seq');
    INSERT INTO ecomm.payments (
        payment_id,
        order_id,
        customer_id,
        payment_method,
        amount,
        paid_at,
        confirmation,
        created_at,
        processor_transaction_id,
        payment_status,
        failure_reason
    )
    VALUES (
        v_payment_id,
        p_order_id,
        p_customer_id,
        v_payment_method,
        round(p_amount, 2),
        p_paid_at,
        NULLIF(btrim(p_confirmation), ''),
        v_now,
        btrim(p_processor_transaction_id),
        v_payment_status,
        CASE
            WHEN v_payment_status = 'FAILED' THEN btrim(p_failure_reason)
            ELSE NULL
        END
    );

    RETURN v_payment_id;
END;
$$;


--
-- Name: release_stock(bigint, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.release_stock(IN p_reservation_id bigint, IN p_reason text, IN p_performed_by text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inventory_id bigint;
    v_order_id bigint;
    v_quantity numeric;
    v_status character varying(20);
    v_quantity_reserved numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Reservation release reason is required';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Reservation release actor is required';
    END IF;

    SELECT inventory_id, order_id, quantity, status
      INTO v_inventory_id, v_order_id, v_quantity, v_status
      FROM ecomm.inventory_reservations
     WHERE reservation_id = p_reservation_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reservation ID % was not found', p_reservation_id;
    END IF;
    IF v_status <> 'ACTIVE' THEN
        RAISE EXCEPTION 'Only active reservations can be released';
    END IF;

    SELECT quantity_reserved
      INTO v_quantity_reserved
      FROM ecomm.inventory
     WHERE inventory_id = v_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', v_inventory_id;
    END IF;
    IF v_quantity_reserved < v_quantity THEN
        RAISE EXCEPTION 'Reserved stock is inconsistent for inventory ID %',
            v_inventory_id;
    END IF;

    UPDATE ecomm.inventory_reservations
       SET status = 'RELEASED',
           released_at = v_now
     WHERE reservation_id = p_reservation_id;

    UPDATE ecomm.inventory
       SET quantity_reserved = quantity_reserved - v_quantity,
           last_updated = v_now
     WHERE inventory_id = v_inventory_id;

    INSERT INTO ecomm.stock_movements (
        movement_id,
        inventory_id,
        movement_type,
        quantity,
        reference_type,
        reference_id,
        reason,
        performed_by,
        created_at
    )
    VALUES (
        nextval('ecomm.stock_movement_seq'),
        v_inventory_id,
        'RELEASE',
        v_quantity,
        'ORDER',
        v_order_id,
        btrim(p_reason),
        btrim(p_performed_by),
        v_now
    );
END;
$$;


--
-- Name: request_refund(bigint, numeric, text, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.request_refund(p_payment_id bigint, p_amount numeric, p_reason text, p_idempotency_key text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_amount numeric;
    v_payment_status character varying(30);
    v_reserved_amount numeric;
    v_refund_id bigint;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Refund amount must be greater than zero';
    END IF;
    IF p_reason IS NULL OR btrim(p_reason) = '' THEN
        RAISE EXCEPTION 'Refund reason is required';
    END IF;
    IF p_idempotency_key IS NULL OR btrim(p_idempotency_key) = '' THEN
        RAISE EXCEPTION 'Refund idempotency key is required';
    END IF;

    SELECT amount, payment_status
      INTO v_payment_amount, v_payment_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;
    IF v_payment_status NOT IN ('CAPTURED', 'SETTLED', 'PARTIALLY_REFUNDED') THEN
        RAISE EXCEPTION 'Payment ID % is not refundable', p_payment_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.refunds
         WHERE idempotency_key = btrim(p_idempotency_key)
    ) THEN
        RAISE EXCEPTION 'Refund idempotency key has already been used';
    END IF;

    SELECT COALESCE(sum(amount), 0)
      INTO v_reserved_amount
      FROM ecomm.refunds
     WHERE payment_id = p_payment_id
       AND refund_status IN ('PENDING', 'APPROVED', 'PROCESSING', 'COMPLETED');
    IF v_reserved_amount + p_amount > v_payment_amount THEN
        RAISE EXCEPTION 'Refunds would exceed payment amount for payment ID %',
            p_payment_id;
    END IF;

    v_refund_id := nextval('ecomm.refund_seq');
    INSERT INTO ecomm.refunds (
        refund_id,
        payment_id,
        amount,
        reason,
        refund_status,
        processor_refund_id,
        idempotency_key,
        requested_at,
        processed_at
    )
    VALUES (
        v_refund_id,
        p_payment_id,
        round(p_amount, 2),
        btrim(p_reason),
        'PENDING',
        NULL,
        btrim(p_idempotency_key),
        clock_timestamp(),
        NULL
    );

    RETURN v_refund_id;
END;
$$;


--
-- Name: reserve_stock(bigint, bigint, numeric, timestamp with time zone, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.reserve_stock(p_inventory_id bigint, p_order_id bigint, p_quantity numeric, p_expires_at timestamp with time zone, p_performed_by text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_quantity_on_hand numeric;
    v_quantity_reserved numeric;
    v_reservation_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        RAISE EXCEPTION 'Reservation quantity must be greater than zero';
    END IF;
    IF p_expires_at IS NULL OR p_expires_at <= v_now THEN
        RAISE EXCEPTION 'Reservation expiry must be in the future';
    END IF;
    IF p_performed_by IS NULL OR btrim(p_performed_by) = '' THEN
        RAISE EXCEPTION 'Reservation actor is required';
    END IF;

    PERFORM 1
      FROM ecomm.orders
     WHERE order_id = p_order_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;

    SELECT quantity_on_hand, quantity_reserved
      INTO v_quantity_on_hand, v_quantity_reserved
      FROM ecomm.inventory
     WHERE inventory_id = p_inventory_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory ID % was not found', p_inventory_id;
    END IF;
    IF p_quantity > v_quantity_on_hand - v_quantity_reserved THEN
        RAISE EXCEPTION 'Insufficient available stock for inventory ID %',
            p_inventory_id;
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.inventory_reservations
         WHERE inventory_id = p_inventory_id
           AND order_id = p_order_id
           AND status = 'ACTIVE'
    ) THEN
        RAISE EXCEPTION 'An active reservation already exists for inventory ID % and order ID %',
            p_inventory_id, p_order_id;
    END IF;

    v_reservation_id := nextval('ecomm.inventory_reservation_seq');
    INSERT INTO ecomm.inventory_reservations (
        reservation_id,
        inventory_id,
        order_id,
        quantity,
        status,
        expires_at,
        created_at,
        released_at
    )
    VALUES (
        v_reservation_id,
        p_inventory_id,
        p_order_id,
        p_quantity,
        'ACTIVE',
        p_expires_at,
        v_now,
        NULL
    );

    UPDATE ecomm.inventory
       SET quantity_reserved = quantity_reserved + p_quantity,
           last_updated = v_now
     WHERE inventory_id = p_inventory_id;

    INSERT INTO ecomm.stock_movements (
        movement_id,
        inventory_id,
        movement_type,
        quantity,
        reference_type,
        reference_id,
        reason,
        performed_by,
        created_at
    )
    VALUES (
        nextval('ecomm.stock_movement_seq'),
        p_inventory_id,
        'RESERVATION',
        p_quantity,
        'ORDER',
        p_order_id,
        NULL,
        btrim(p_performed_by),
        v_now
    );

    RETURN v_reservation_id;
END;
$$;


--
-- Name: retry_payment(bigint, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.retry_payment(p_payment_id bigint, p_idempotency_key text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_status character varying(30);
    v_attempt_count bigint;
    v_attempt_id bigint;
BEGIN
    IF p_idempotency_key IS NULL OR btrim(p_idempotency_key) = '' THEN
        RAISE EXCEPTION 'Payment retry idempotency key is required';
    END IF;

    SELECT payment_status
      INTO v_payment_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;
    IF v_payment_status <> 'FAILED' THEN
        RAISE EXCEPTION 'Only failed payments can be retried';
    END IF;
    IF EXISTS (
        SELECT 1
          FROM ecomm.payment_attempts
         WHERE idempotency_key = btrim(p_idempotency_key)
    ) THEN
        RAISE EXCEPTION 'Payment retry idempotency key has already been used';
    END IF;

    SELECT count(*)
      INTO v_attempt_count
      FROM ecomm.payment_attempts
     WHERE payment_id = p_payment_id;
    IF v_attempt_count >= 5 THEN
        RAISE EXCEPTION 'Payment retry limit has been reached';
    END IF;

    v_attempt_id := nextval('ecomm.payment_attempt_seq');
    INSERT INTO ecomm.payment_attempts (
        payment_attempt_id,
        payment_id,
        attempt_number,
        idempotency_key,
        attempt_status,
        processor_transaction_id,
        failure_reason,
        attempted_at
    )
    VALUES (
        v_attempt_id,
        p_payment_id,
        v_attempt_count + 1,
        btrim(p_idempotency_key),
        'STARTED',
        NULL,
        NULL,
        clock_timestamp()
    );

    UPDATE ecomm.payments
       SET payment_status = 'PENDING',
           failure_reason = NULL
     WHERE payment_id = p_payment_id;

    RETURN v_attempt_id;
END;
$$;


--
-- Name: review_fraud(bigint, text, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.review_fraud(IN p_fraud_review_id bigint, IN p_decision text, IN p_reviewer text, IN p_notes text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id bigint;
    v_review_status character varying(30);
    v_decision text := upper(btrim(p_decision));
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_decision IS NULL OR v_decision NOT IN ('APPROVE', 'REJECT') THEN
        RAISE EXCEPTION 'Unsupported fraud decision %', p_decision;
    END IF;
    IF p_reviewer IS NULL OR btrim(p_reviewer) = '' THEN
        RAISE EXCEPTION 'Fraud reviewer is required';
    END IF;
    IF p_notes IS NULL OR btrim(p_notes) = '' THEN
        RAISE EXCEPTION 'Fraud review notes are required';
    END IF;

    SELECT payment_id, review_status
      INTO v_payment_id, v_review_status
      FROM ecomm.fraud_review_queue
     WHERE fraud_review_id = p_fraud_review_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Fraud review ID % was not found', p_fraud_review_id;
    END IF;
    IF v_review_status NOT IN ('PENDING', 'IN_REVIEW') THEN
        RAISE EXCEPTION 'Fraud review ID % is already closed', p_fraud_review_id;
    END IF;

    UPDATE ecomm.fraud_review_queue
       SET review_status = CASE
               WHEN v_decision = 'APPROVE' THEN 'APPROVED'
               ELSE 'REJECTED'
           END,
           reviewed_at = v_now,
           reviewed_by = btrim(p_reviewer),
           review_notes = btrim(p_notes)
     WHERE fraud_review_id = p_fraud_review_id;

    IF v_decision = 'REJECT' THEN
        UPDATE ecomm.payments
           SET payment_status = 'FAILED',
               failure_reason = 'Rejected by fraud review'
         WHERE payment_id = v_payment_id
           AND payment_status IN ('PENDING', 'AUTHORIZED');
    END IF;
END;
$$;


--
-- Name: set_item_disposition(bigint, bigint, text, text, numeric); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.set_item_disposition(IN p_return_request_id bigint, IN p_return_item_id bigint, IN p_disposition text, IN p_item_condition text, IN p_refund_amount numeric)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_status character varying(30);
    v_disposition character varying(30) := upper(btrim(p_disposition));
BEGIN
    IF v_disposition IS NULL OR v_disposition NOT IN (
        'RESTOCK',
        'REFURBISH',
        'RETURN_TO_VENDOR',
        'SCRAP',
        'REJECTED'
    ) THEN
        RAISE EXCEPTION 'Unsupported return disposition %', p_disposition;
    END IF;
    IF p_item_condition IS NULL OR btrim(p_item_condition) = '' THEN
        RAISE EXCEPTION 'Return item condition is required';
    END IF;
    IF v_disposition = 'REJECTED'
       AND p_refund_amount IS NOT NULL
       AND p_refund_amount > 0 THEN
        RAISE EXCEPTION 'Rejected return items cannot have a refund amount';
    END IF;
    IF v_disposition <> 'REJECTED' AND p_refund_amount IS NULL THEN
        RAISE EXCEPTION 'Accepted return items require a refund amount';
    END IF;
    IF p_refund_amount IS NOT NULL AND p_refund_amount < 0 THEN
        RAISE EXCEPTION 'Return item refund amount cannot be negative';
    END IF;

    SELECT return_status
      INTO v_status
      FROM ecomm.return_requests
     WHERE return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return request ID % was not found',
            p_return_request_id;
    END IF;
    IF v_status NOT IN ('RECEIVED', 'INSPECTED') THEN
        RAISE EXCEPTION 'Item disposition cannot be set in return state %',
            v_status;
    END IF;

    PERFORM 1
      FROM ecomm.return_items
     WHERE return_item_id = p_return_item_id
       AND return_request_id = p_return_request_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Return item ID % does not belong to return request ID %',
            p_return_item_id, p_return_request_id;
    END IF;

    UPDATE ecomm.return_items
       SET disposition = v_disposition,
           item_condition = btrim(p_item_condition),
           refund_amount = CASE
               WHEN v_disposition = 'REJECTED' THEN COALESCE(p_refund_amount, 0)
               ELSE round(p_refund_amount, 2)
           END
     WHERE return_item_id = p_return_item_id;

    UPDATE ecomm.return_requests
       SET return_status = 'INSPECTED'
     WHERE return_request_id = p_return_request_id;
END;
$$;


--
-- Name: submit_order(bigint, bigint, numeric, text); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.submit_order(p_customer_id bigint, p_cart_id bigint, p_total_amount numeric, p_requested_by text) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_cart_customer_id bigint;
    v_cart_status character varying(20);
    v_cart_expires_at timestamp with time zone;
    v_cart_total numeric;
    v_order_id bigint;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_total_amount IS NULL OR p_total_amount < 0 THEN
        RAISE EXCEPTION 'Order total must be nonnegative';
    END IF;
    IF p_requested_by IS NULL OR btrim(p_requested_by) = '' THEN
        RAISE EXCEPTION 'Order requester is required';
    END IF;

    PERFORM 1
      FROM ecomm.customers
     WHERE customer_id = p_customer_id
       AND is_active = 'Y';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active customer ID % was not found', p_customer_id;
    END IF;

    SELECT customer_id, status, expires_at
      INTO v_cart_customer_id, v_cart_status, v_cart_expires_at
      FROM ecomm.shopping_carts
     WHERE cart_id = p_cart_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Cart ID % was not found', p_cart_id;
    END IF;
    IF v_cart_customer_id <> p_customer_id THEN
        RAISE EXCEPTION 'Cart ID % does not belong to customer ID %',
            p_cart_id, p_customer_id;
    END IF;
    IF v_cart_status <> 'ACTIVE' OR v_cart_expires_at <= v_now THEN
        RAISE EXCEPTION 'Cart ID % is not active', p_cart_id;
    END IF;

    SELECT COALESCE(
               sum((unit_price - unit_discount) * quantity),
               0
           )
      INTO v_cart_total
      FROM ecomm.cart_items
     WHERE cart_id = p_cart_id;
    IF v_cart_total <= 0 THEN
        RAISE EXCEPTION 'Cart ID % contains no billable items', p_cart_id;
    END IF;
    IF round(v_cart_total, 2) <> round(p_total_amount, 2) THEN
        RAISE EXCEPTION 'Cart total % does not match submitted total %',
            v_cart_total, p_total_amount;
    END IF;

    v_order_id := nextval('ecomm.order_seq');
    INSERT INTO ecomm.orders (
        order_id,
        customer_id,
        order_date,
        status,
        total_amount,
        created_at,
        updated_at
    )
    VALUES (
        v_order_id,
        p_customer_id,
        v_now,
        'PENDING',
        round(p_total_amount, 2),
        v_now,
        v_now
    );

    INSERT INTO ecomm.order_status_history (
        history_id,
        order_id,
        previous_status,
        new_status,
        changed_at,
        changed_by,
        notes
    )
    VALUES (
        nextval('ecomm.order_status_history_seq'),
        v_order_id,
        NULL,
        'PENDING',
        v_now,
        btrim(p_requested_by),
        'Order submitted'
    );

    RETURN v_order_id;
END;
$$;


--
-- Name: submit_purchase_order(bigint); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.submit_purchase_order(IN p_purchase_order_id bigint)
    LANGUAGE plpgsql
    AS $$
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
$$;


--
-- Name: update_payment_status(bigint, text, text, text, timestamp with time zone); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.update_payment_status(IN p_payment_id bigint, IN p_status text, IN p_confirmation text, IN p_failure_reason text, IN p_paid_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_previous_status character varying(30);
    v_status character varying(30) := upper(btrim(p_status));
    v_allowed boolean;
BEGIN
    IF v_status IS NULL OR v_status NOT IN (
        'PENDING',
        'AUTHORIZED',
        'CAPTURED',
        'SETTLED',
        'FAILED',
        'VOIDED',
        'PARTIALLY_REFUNDED',
        'REFUNDED'
    ) THEN
        RAISE EXCEPTION 'Unsupported payment status %', p_status;
    END IF;

    SELECT payment_status
      INTO v_previous_status
      FROM ecomm.payments
     WHERE payment_id = p_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', p_payment_id;
    END IF;

    v_allowed := CASE v_previous_status
        WHEN 'PENDING' THEN v_status IN ('AUTHORIZED', 'FAILED', 'VOIDED')
        WHEN 'AUTHORIZED' THEN v_status IN ('CAPTURED', 'FAILED', 'VOIDED')
        WHEN 'CAPTURED' THEN
            v_status IN ('SETTLED', 'PARTIALLY_REFUNDED', 'REFUNDED')
        WHEN 'SETTLED' THEN v_status IN ('PARTIALLY_REFUNDED', 'REFUNDED')
        WHEN 'FAILED' THEN v_status IN ('PENDING', 'AUTHORIZED')
        WHEN 'PARTIALLY_REFUNDED' THEN v_status = 'REFUNDED'
        ELSE false
    END;
    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Payment ID % cannot transition from % to %',
            p_payment_id, v_previous_status, v_status;
    END IF;
    IF v_status = 'FAILED'
       AND (p_failure_reason IS NULL OR btrim(p_failure_reason) = '') THEN
        RAISE EXCEPTION 'Failed payments require a failure reason';
    END IF;
    IF v_status IN ('CAPTURED', 'SETTLED') AND p_paid_at IS NULL THEN
        RAISE EXCEPTION 'Captured or settled payments require a payment time';
    END IF;

    UPDATE ecomm.payments
       SET payment_status = v_status,
           confirmation = COALESCE(NULLIF(btrim(p_confirmation), ''), confirmation),
           failure_reason = CASE
               WHEN v_status = 'FAILED' THEN btrim(p_failure_reason)
               ELSE NULL
           END,
           paid_at = COALESCE(p_paid_at, paid_at)
     WHERE payment_id = p_payment_id;
END;
$$;


--
-- Name: update_refund_status(bigint, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.update_refund_status(IN p_refund_id bigint, IN p_status text, IN p_processor_refund_id text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id bigint;
    v_payment_amount numeric;
    v_previous_status character varying(30);
    v_status character varying(30) := upper(btrim(p_status));
    v_allowed boolean;
    v_completed_amount numeric;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF v_status IS NULL OR v_status NOT IN (
        'PENDING',
        'APPROVED',
        'PROCESSING',
        'COMPLETED',
        'REJECTED',
        'FAILED',
        'CANCELLED'
    ) THEN
        RAISE EXCEPTION 'Unsupported refund status %', p_status;
    END IF;

    SELECT payment_id
      INTO v_payment_id
      FROM ecomm.refunds
     WHERE refund_id = p_refund_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Refund ID % was not found', p_refund_id;
    END IF;

    SELECT amount
      INTO v_payment_amount
      FROM ecomm.payments
     WHERE payment_id = v_payment_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % was not found', v_payment_id;
    END IF;

    SELECT refund_status
      INTO v_previous_status
      FROM ecomm.refunds
     WHERE refund_id = p_refund_id
     FOR UPDATE;

    v_allowed := CASE v_previous_status
        WHEN 'PENDING' THEN
            v_status IN ('APPROVED', 'REJECTED', 'FAILED', 'CANCELLED')
        WHEN 'APPROVED' THEN
            v_status IN ('PROCESSING', 'REJECTED', 'FAILED', 'CANCELLED')
        WHEN 'PROCESSING' THEN v_status IN ('COMPLETED', 'FAILED')
        ELSE false
    END;
    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Refund ID % cannot transition from % to %',
            p_refund_id, v_previous_status, v_status;
    END IF;
    IF v_status = 'COMPLETED'
       AND (
            p_processor_refund_id IS NULL
            OR btrim(p_processor_refund_id) = ''
       ) THEN
        RAISE EXCEPTION 'Completed refunds require a processor refund identifier';
    END IF;

    UPDATE ecomm.refunds
       SET refund_status = v_status,
           processor_refund_id = COALESCE(
               NULLIF(btrim(p_processor_refund_id), ''),
               processor_refund_id
           ),
           processed_at = CASE
               WHEN v_status IN ('COMPLETED', 'REJECTED', 'FAILED', 'CANCELLED')
                   THEN v_now
               ELSE processed_at
           END
     WHERE refund_id = p_refund_id;

    IF v_status = 'COMPLETED' THEN
        SELECT COALESCE(sum(amount), 0)
          INTO v_completed_amount
          FROM ecomm.refunds
         WHERE payment_id = v_payment_id
           AND refund_status = 'COMPLETED';

        UPDATE ecomm.payments
           SET payment_status = CASE
               WHEN v_completed_amount >= v_payment_amount THEN 'REFUNDED'
               ELSE 'PARTIALLY_REFUNDED'
           END
         WHERE payment_id = v_payment_id;
    END IF;
END;
$$;


--
-- Name: update_status(bigint, text, text, text); Type: PROCEDURE; Schema: ecomm; Owner: -
--

CREATE PROCEDURE ecomm.update_status(IN p_order_id bigint, IN p_new_status text, IN p_changed_by text, IN p_notes text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_previous_status character varying(20);
    v_new_status character varying(20) := upper(btrim(p_new_status));
    v_allowed boolean;
    v_now timestamp with time zone := clock_timestamp();
BEGIN
    IF p_changed_by IS NULL OR btrim(p_changed_by) = '' THEN
        RAISE EXCEPTION 'Order status actor is required';
    END IF;
    IF v_new_status IS NULL OR v_new_status NOT IN (
        'PENDING',
        'CONFIRMED',
        'PROCESSING',
        'SHIPPED',
        'DELIVERED',
        'CANCELLED'
    ) THEN
        RAISE EXCEPTION 'Unsupported order status %', p_new_status;
    END IF;

    SELECT status
      INTO v_previous_status
      FROM ecomm.orders
     WHERE order_id = p_order_id
     FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order ID % was not found', p_order_id;
    END IF;

    v_allowed := CASE v_previous_status
        WHEN 'PENDING' THEN v_new_status IN ('CONFIRMED', 'CANCELLED')
        WHEN 'CONFIRMED' THEN v_new_status IN ('PROCESSING', 'CANCELLED')
        WHEN 'PROCESSING' THEN v_new_status IN ('SHIPPED', 'CANCELLED')
        WHEN 'SHIPPED' THEN v_new_status = 'DELIVERED'
        ELSE false
    END;
    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Order ID % cannot transition from % to %',
            p_order_id, v_previous_status, v_new_status;
    END IF;

    UPDATE ecomm.orders
       SET status = v_new_status,
           updated_at = v_now
     WHERE order_id = p_order_id;

    INSERT INTO ecomm.order_status_history (
        history_id,
        order_id,
        previous_status,
        new_status,
        changed_at,
        changed_by,
        notes
    )
    VALUES (
        nextval('ecomm.order_status_history_seq'),
        p_order_id,
        v_previous_status,
        v_new_status,
        v_now,
        btrim(p_changed_by),
        NULLIF(btrim(p_notes), '')
    );
END;
$$;


--
-- Name: validate_coupon(text, bigint, numeric, timestamp with time zone); Type: FUNCTION; Schema: ecomm; Owner: -
--

CREATE FUNCTION ecomm.validate_coupon(p_coupon_code text, p_customer_id bigint, p_subtotal numeric, p_as_of timestamp with time zone) RETURNS integer
    LANGUAGE plpgsql STABLE
    AS $_$
DECLARE
    -- Oracle treats an empty or blank code as NULL.
    v_code text := NULLIF(upper(btrim(p_coupon_code)), '');
    v_as_of timestamp with time zone := COALESCE(p_as_of, statement_timestamp());
    v_customer_count bigint;
    v_order_count bigint;
    v_customer_uses bigint;
    v_number numeric;
    v_rule_matches boolean;
    v_all_rules_match boolean;
    v_expected_first_order boolean;
    v_coupon record;
    v_rule record;
BEGIN
    IF v_code IS NULL OR p_subtotal IS NULL OR p_subtotal < 0 OR p_customer_id IS NULL THEN
        RETURN 0;
    END IF;

    SELECT count(*)
      INTO v_customer_count
      FROM ecomm.customers
     WHERE customer_id = p_customer_id
       AND is_active = 'Y';
    IF v_customer_count = 0 THEN
        RETURN 0;
    END IF;

    SELECT count(*)
      INTO v_order_count
      FROM ecomm.orders
     WHERE customer_id = p_customer_id;

    FOR v_coupon IN
        SELECT coupon.coupon_id, coupon.promotion_id, coupon.per_customer_limit
          FROM ecomm.coupons coupon
          JOIN ecomm.promotions promotion
            ON promotion.promotion_id = coupon.promotion_id
         WHERE upper(coupon.code) = v_code
           AND coupon.is_active = 'Y'
           AND promotion.is_active = 'Y'
           AND coupon.valid_from <= v_as_of
           AND coupon.valid_to > v_as_of
           AND promotion.valid_from <= v_as_of
           AND promotion.valid_to > v_as_of
           AND (coupon.usage_limit IS NULL OR coupon.usage_count < coupon.usage_limit)
           AND (promotion.usage_limit IS NULL OR promotion.usage_count < promotion.usage_limit)
         ORDER BY promotion.priority DESC, promotion.promotion_id, coupon.coupon_id
    LOOP
        v_all_rules_match := true;
        IF v_coupon.per_customer_limit IS NOT NULL THEN
            -- CHECKED_OUT carts are the only available per-customer coupon-use evidence.
            SELECT count(*)
              INTO v_customer_uses
              FROM ecomm.shopping_carts
             WHERE customer_id = p_customer_id
               AND status = 'CHECKED_OUT'
               AND upper(coupon_code) = v_code;
            IF v_customer_uses >= v_coupon.per_customer_limit THEN
                v_all_rules_match := false;
            END IF;
        END IF;

        IF v_all_rules_match THEN
            FOR v_rule IN
                SELECT rule_type, rule_operator, rule_value
                  FROM ecomm.promotion_rules
                 WHERE promotion_id = v_coupon.promotion_id
                 ORDER BY promotion_rule_id
            LOOP
                v_rule_matches := false;
                IF v_rule.rule_type = 'MINIMUM_SUBTOTAL' THEN
                    IF btrim(v_rule.rule_value) ~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$' THEN
                        -- Equivalent to the Oracle DECIMAL_NUMBER helper for values accepted by the pattern.
                        v_number := CAST(btrim(v_rule.rule_value) AS numeric);
                        v_rule_matches := CASE v_rule.rule_operator
                            WHEN 'EQUALS' THEN p_subtotal = v_number
                            WHEN 'NOT_EQUALS' THEN p_subtotal <> v_number
                            WHEN 'GREATER_THAN' THEN p_subtotal > v_number
                            WHEN 'GREATER_THAN_OR_EQUAL' THEN p_subtotal >= v_number
                            WHEN 'LESS_THAN' THEN p_subtotal < v_number
                            -- TO_CHAR(p_subtotal, 'TM9') renders the minimal form without a leading zero.
                            WHEN 'IN' THEN strpos(
                                ',' || regexp_replace(v_rule.rule_value, '[[:space:]]', '', 'g') || ',',
                                ',' || regexp_replace(CAST(trim_scale(p_subtotal) AS text), '^(-?)0[.]', '\1.') || ','
                            ) > 0
                            ELSE false
                        END;
                    END IF;
                ELSIF v_rule.rule_type = 'FIRST_ORDER' THEN
                    v_expected_first_order := upper(btrim(v_rule.rule_value)) IN ('Y', 'YES', 'TRUE', '1');
                    v_rule_matches := CASE v_rule.rule_operator
                        WHEN 'EQUALS' THEN (v_order_count = 0) = v_expected_first_order
                        WHEN 'NOT_EQUALS' THEN (v_order_count = 0) <> v_expected_first_order
                        ELSE false
                    END;
                END IF;

                -- Product, quantity, and segment rules lack provable context in this signature.
                IF v_rule_matches IS NULL OR NOT v_rule_matches THEN
                    v_all_rules_match := false;
                    EXIT;
                END IF;
            END LOOP;
        END IF;

        IF v_all_rules_match THEN
            RETURN 1;
        END IF;
    END LOOP;
    RETURN 0;
EXCEPTION
    -- Oracle VALUE_ERROR, INVALID_NUMBER, and ORA-01426 numeric overflow return 0.
    WHEN invalid_text_representation OR numeric_value_out_of_range OR string_data_right_truncation THEN
        RETURN 0;
END;
$_$;


--
-- Name: audit_event_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.audit_event_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: audit_events; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.audit_events (
    audit_event_id bigint NOT NULL,
    event_type character varying(80) NOT NULL,
    entity_type character varying(80) NOT NULL,
    entity_id character varying(100) NOT NULL,
    actor character varying(200) NOT NULL,
    correlation_id character varying(100),
    event_payload text,
    source_ip character varying(64),
    occurred_at timestamp with time zone NOT NULL
);


--
-- Name: carrier_event_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.carrier_event_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: carrier_events; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.carrier_events (
    carrier_event_id bigint NOT NULL,
    shipment_id bigint NOT NULL,
    event_code character varying(40) NOT NULL,
    event_description character varying(500) NOT NULL,
    event_location character varying(200),
    event_time timestamp with time zone NOT NULL,
    received_at timestamp with time zone NOT NULL,
    CONSTRAINT carrier_events_code_check CHECK (((event_code)::text = ANY ((ARRAY['LABEL_CREATED'::character varying, 'PICKED_UP'::character varying, 'IN_TRANSIT'::character varying, 'OUT_FOR_DELIVERY'::character varying, 'DELIVERED'::character varying, 'DELIVERY_EXCEPTION'::character varying, 'RETURNED_TO_SENDER'::character varying])::text[])))
);


--
-- Name: cart_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.cart_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: cart_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.cart_items (
    cart_item_id bigint NOT NULL,
    cart_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity numeric(10,2) NOT NULL,
    unit_price numeric(12,2) NOT NULL,
    unit_discount numeric(12,2) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT cart_items_discount_check CHECK (((unit_discount >= (0)::numeric) AND (unit_discount <= unit_price))),
    CONSTRAINT cart_items_price_check CHECK ((unit_price >= (0)::numeric)),
    CONSTRAINT cart_items_quantity_check CHECK ((quantity > (0)::numeric))
);


--
-- Name: categories; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.categories (
    category_id bigint NOT NULL,
    category_name character varying(100) NOT NULL
);


--
-- Name: category_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.category_seq
    START WITH 5
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: countries; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.countries (
    country_id character varying(2) NOT NULL,
    country_name character varying(100) NOT NULL,
    region_id bigint NOT NULL
);


--
-- Name: coupon_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.coupon_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: coupons; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.coupons (
    coupon_id bigint NOT NULL,
    code character varying(50) NOT NULL,
    promotion_id bigint NOT NULL,
    valid_from timestamp with time zone NOT NULL,
    valid_to timestamp with time zone NOT NULL,
    usage_limit bigint,
    usage_count bigint NOT NULL,
    per_customer_limit integer,
    is_active character(1) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT coupons_active_check CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT coupons_usage_check CHECK (((usage_count >= 0) AND ((usage_limit IS NULL) OR (usage_limit >= usage_count)) AND ((per_customer_limit IS NULL) OR (per_customer_limit > 0)))),
    CONSTRAINT coupons_window_check CHECK ((valid_to > valid_from))
);


--
-- Name: customer_address_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.customer_address_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: customer_addresses; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.customer_addresses (
    address_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    address_type character varying(20) NOT NULL,
    label character varying(80) NOT NULL,
    street character varying(250) NOT NULL,
    city character varying(120) NOT NULL,
    state character varying(120),
    zip character varying(20) NOT NULL,
    country_code character varying(2) NOT NULL,
    is_default character(1) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT customer_addresses_country_code_check CHECK ((char_length((country_code)::text) = 2)),
    CONSTRAINT customer_addresses_default_check CHECK ((is_default = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT customer_addresses_type_check CHECK (((address_type)::text = ANY ((ARRAY['HOME'::character varying, 'BILLING'::character varying, 'SHIPPING'::character varying, 'OTHER'::character varying])::text[])))
);


--
-- Name: customers; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.customers (
    customer_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    email character varying(100),
    home_address_street character varying(100),
    home_address_city character varying(50),
    home_address_zip character varying(10),
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    is_active character(1) DEFAULT 'Y'::bpchar
);


--
-- Name: orders; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.orders (
    order_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    order_date timestamp without time zone NOT NULL,
    status character varying(20) NOT NULL,
    total_amount numeric(12,2) NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone
);


--
-- Name: customer_lifetime_value_v; Type: VIEW; Schema: ecomm; Owner: -
--

CREATE VIEW ecomm.customer_lifetime_value_v AS
 SELECT c.customer_id,
    (c.name)::text AS customer_name,
    (c.email)::text AS email,
    count(o.order_id) AS order_count,
    COALESCE(sum(o.total_amount), (0)::numeric) AS total_spent,
    COALESCE(avg(o.total_amount), (0)::numeric) AS average_order_value,
    (min(o.order_date))::timestamp with time zone AS first_order_at,
    (max(o.order_date))::timestamp with time zone AS last_order_at,
        CASE
            WHEN (COALESCE(sum(o.total_amount), (0)::numeric) >= (10000)::numeric) THEN 'PLATINUM'::text
            WHEN (COALESCE(sum(o.total_amount), (0)::numeric) >= (5000)::numeric) THEN 'GOLD'::text
            WHEN (COALESCE(sum(o.total_amount), (0)::numeric) >= (1000)::numeric) THEN 'SILVER'::text
            ELSE 'BRONZE'::text
        END AS lifetime_value_tier
   FROM (ecomm.customers c
     LEFT JOIN ecomm.orders o ON (((o.customer_id = c.customer_id) AND ((o.status)::text <> 'CANCELLED'::text))))
  GROUP BY c.customer_id, c.name, c.email;


--
-- Name: customer_preference_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.customer_preference_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: customer_preferences; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.customer_preferences (
    preference_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    preference_key character varying(80) NOT NULL,
    preference_value character varying(500) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL
);


--
-- Name: customer_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.customer_seq
    START WITH 3
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: department_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.department_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: departments; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.departments (
    department_id bigint NOT NULL,
    department_name character varying(100) NOT NULL,
    manager_id bigint,
    location_id bigint
);


--
-- Name: employees; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.employees (
    employee_id bigint NOT NULL,
    first_name character varying(20),
    last_name character varying(25) NOT NULL,
    email character varying(25) NOT NULL,
    phone_number character varying(20),
    hire_date date NOT NULL,
    job_id character varying(10) NOT NULL,
    salary numeric(8,2),
    commission_pct numeric(2,2),
    manager_id bigint,
    department_id bigint,
    CONSTRAINT employees_commission_check CHECK (((commission_pct IS NULL) OR ((commission_pct >= (0)::numeric) AND (commission_pct <= 0.99)))),
    CONSTRAINT employees_salary_check CHECK (((salary IS NULL) OR (salary >= (0)::numeric)))
);


--
-- Name: jobs; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.jobs (
    job_id character varying(10) NOT NULL,
    job_title character varying(100) NOT NULL,
    min_salary numeric(10,2),
    max_salary numeric(10,2),
    CONSTRAINT jobs_salary_range_check CHECK (((min_salary IS NULL) OR (max_salary IS NULL) OR (min_salary <= max_salary)))
);


--
-- Name: locations; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.locations (
    location_id bigint NOT NULL,
    street_address character varying(200),
    postal_code character varying(20),
    city character varying(100) NOT NULL,
    state_province character varying(100),
    country_id character varying(2) NOT NULL
);


--
-- Name: employee_directory_v; Type: VIEW; Schema: ecomm; Owner: -
--

CREATE VIEW ecomm.employee_directory_v AS
 SELECT e.employee_id,
    e.first_name,
    e.last_name,
    e.email,
    e.phone_number,
    e.hire_date,
    e.job_id,
    j.job_title,
    e.manager_id,
    e.department_id,
    d.department_name,
    d.location_id,
    l.city,
    l.state_province,
    l.country_id
   FROM (((ecomm.employees e
     JOIN ecomm.jobs j ON (((j.job_id)::text = (e.job_id)::text)))
     LEFT JOIN ecomm.departments d ON ((d.department_id = e.department_id)))
     LEFT JOIN ecomm.locations l ON ((l.location_id = d.location_id)));


--
-- Name: employees2_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.employees2_seq
    START WITH 3
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: employees_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.employees_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: fraud_review_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.fraud_review_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: fraud_review_queue; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.fraud_review_queue (
    fraud_review_id bigint DEFAULT nextval('ecomm.fraud_review_seq'::regclass) NOT NULL,
    payment_id bigint NOT NULL,
    order_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    risk_score numeric(5,2) NOT NULL,
    risk_reason text NOT NULL,
    review_status character varying(30) NOT NULL,
    queued_at timestamp with time zone NOT NULL,
    reviewed_at timestamp with time zone,
    reviewed_by character varying(200),
    review_notes character varying(2000)
);


--
-- Name: goods_receipt_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.goods_receipt_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: goods_receipts; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.goods_receipts (
    goods_receipt_id bigint NOT NULL,
    purchase_order_id bigint NOT NULL,
    purchase_order_item_id bigint NOT NULL,
    product_id bigint NOT NULL,
    received_quantity integer NOT NULL,
    rejected_quantity integer NOT NULL,
    receipt_reference character varying(100) NOT NULL,
    received_by character varying(200) NOT NULL,
    received_at timestamp with time zone NOT NULL,
    notes character varying(1000),
    CONSTRAINT goods_receipts_quantity_check CHECK (((received_quantity > 0) AND (rejected_quantity >= 0)))
);


--
-- Name: inventory; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.inventory (
    inventory_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity_on_hand numeric(10,2) DEFAULT 0,
    quantity_reserved numeric(10,2) DEFAULT 0,
    reorder_level numeric(10,2) DEFAULT 0,
    maximum_stock numeric(10,2) DEFAULT 1000,
    location character varying(50),
    last_updated timestamp without time zone,
    created_at timestamp without time zone
);


--
-- Name: inventory_audit_log; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.inventory_audit_log (
    audit_id bigint NOT NULL,
    inventory_id bigint NOT NULL,
    operation character varying(20) NOT NULL,
    old_quantity_on_hand numeric,
    new_quantity_on_hand numeric,
    old_quantity_reserved numeric,
    new_quantity_reserved numeric,
    changed_by character varying(100),
    changed_at timestamp with time zone NOT NULL
);


--
-- Name: inventory_audit_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.inventory_audit_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: inventory_reservation_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.inventory_reservation_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: inventory_reservations; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.inventory_reservations (
    reservation_id bigint NOT NULL,
    inventory_id bigint NOT NULL,
    order_id bigint NOT NULL,
    quantity numeric NOT NULL,
    status character varying(20) NOT NULL,
    expires_at timestamp with time zone,
    created_at timestamp with time zone NOT NULL,
    released_at timestamp with time zone,
    CONSTRAINT inventory_reservations_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT inventory_reservations_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'RELEASED'::character varying, 'CONSUMED'::character varying, 'EXPIRED'::character varying])::text[])))
);


--
-- Name: inventory_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.inventory_seq
    START WITH 6
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: location_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.location_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: loyalty_account_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.loyalty_account_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: loyalty_accounts; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.loyalty_accounts (
    loyalty_account_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    points_balance bigint NOT NULL,
    tier character varying(20) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT loyalty_accounts_balance_check CHECK ((points_balance >= 0)),
    CONSTRAINT loyalty_accounts_tier_check CHECK (((tier)::text = ANY ((ARRAY['BRONZE'::character varying, 'SILVER'::character varying, 'GOLD'::character varying, 'PLATINUM'::character varying])::text[])))
);


--
-- Name: loyalty_transaction_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.loyalty_transaction_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: loyalty_transactions; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.loyalty_transactions (
    loyalty_transaction_id bigint NOT NULL,
    loyalty_account_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    transaction_type character varying(20) NOT NULL,
    points_delta bigint NOT NULL,
    balance_after bigint NOT NULL,
    external_reference character varying(100) NOT NULL,
    description character varying(500),
    created_at timestamp with time zone NOT NULL,
    CONSTRAINT loyalty_transactions_balance_check CHECK ((balance_after >= 0)),
    CONSTRAINT loyalty_transactions_type_check CHECK (((transaction_type)::text = ANY ((ARRAY['CREDIT'::character varying, 'REDEMPTION'::character varying])::text[])))
);


--
-- Name: order_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.order_item_seq
    START WITH 4
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: order_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.order_items (
    order_item_id bigint NOT NULL,
    order_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity numeric(10,2) NOT NULL,
    unit_price numeric(10,2) NOT NULL
);


--
-- Name: order_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.order_seq
    START WITH 3
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: order_status_history; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.order_status_history (
    history_id bigint NOT NULL,
    order_id bigint NOT NULL,
    previous_status character varying(20),
    new_status character varying(20) NOT NULL,
    changed_at timestamp with time zone NOT NULL,
    changed_by character varying(100) NOT NULL,
    notes character varying(500),
    CONSTRAINT order_status_history_new_check CHECK (((new_status)::text = ANY ((ARRAY['PENDING'::character varying, 'CONFIRMED'::character varying, 'PROCESSING'::character varying, 'SHIPPED'::character varying, 'DELIVERED'::character varying, 'CANCELLED'::character varying])::text[]))),
    CONSTRAINT order_status_history_previous_check CHECK (((previous_status IS NULL) OR ((previous_status)::text = ANY ((ARRAY['PENDING'::character varying, 'CONFIRMED'::character varying, 'PROCESSING'::character varying, 'SHIPPED'::character varying, 'DELIVERED'::character varying, 'CANCELLED'::character varying])::text[]))))
);


--
-- Name: order_status_history_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.order_status_history_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: payment_attempt_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.payment_attempt_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: payment_attempts; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.payment_attempts (
    payment_attempt_id bigint NOT NULL,
    payment_id bigint NOT NULL,
    attempt_number integer NOT NULL,
    idempotency_key character varying(100) NOT NULL,
    attempt_status character varying(30) NOT NULL,
    processor_transaction_id character varying(150),
    failure_reason character varying(500),
    attempted_at timestamp with time zone NOT NULL,
    CONSTRAINT payment_attempts_number_check CHECK ((attempt_number > 0)),
    CONSTRAINT payment_attempts_status_check CHECK (((attempt_status)::text = ANY ((ARRAY['STARTED'::character varying, 'SUCCEEDED'::character varying, 'FAILED'::character varying])::text[])))
);


--
-- Name: payment_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.payment_seq
    START WITH 2
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payments; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.payments (
    payment_id bigint NOT NULL,
    order_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    payment_method character varying(30) NOT NULL,
    amount numeric(12,2) NOT NULL,
    paid_at timestamp without time zone NOT NULL,
    confirmation character varying(100),
    created_at timestamp without time zone,
    processor_transaction_id character varying(100),
    payment_status character varying(20) DEFAULT 'PENDING'::character varying,
    failure_reason character varying(500)
);


--
-- Name: price_list_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.price_list_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: price_list_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.price_list_items (
    price_list_item_id bigint NOT NULL,
    price_list_id bigint NOT NULL,
    product_id bigint NOT NULL,
    price numeric(12,2) NOT NULL,
    minimum_quantity numeric(10,2) NOT NULL,
    valid_from timestamp with time zone NOT NULL,
    valid_to timestamp with time zone,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT price_list_items_price_check CHECK ((price >= (0)::numeric)),
    CONSTRAINT price_list_items_quantity_check CHECK ((minimum_quantity > (0)::numeric)),
    CONSTRAINT price_list_items_window_check CHECK (((valid_to IS NULL) OR (valid_to > valid_from)))
);


--
-- Name: price_list_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.price_list_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: price_lists; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.price_lists (
    price_list_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    currency_code character varying(3) NOT NULL,
    valid_from timestamp with time zone NOT NULL,
    valid_to timestamp with time zone,
    is_active character(1) NOT NULL,
    priority integer NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT price_lists_active_check CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT price_lists_window_check CHECK (((valid_to IS NULL) OR (valid_to > valid_from)))
);


--
-- Name: product_attribute_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.product_attribute_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: product_attribute_value_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.product_attribute_value_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: product_attribute_values; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.product_attribute_values (
    value_id bigint NOT NULL,
    product_id bigint NOT NULL,
    attribute_id bigint NOT NULL,
    attribute_value character varying(1000) NOT NULL
);


--
-- Name: product_attributes; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.product_attributes (
    attribute_id bigint NOT NULL,
    attribute_name character varying(120) NOT NULL,
    data_type character varying(20) NOT NULL,
    is_required character(1) NOT NULL,
    CONSTRAINT product_attributes_data_type_check CHECK (((data_type)::text = ANY ((ARRAY['TEXT'::character varying, 'NUMBER'::character varying, 'BOOLEAN'::character varying, 'DATE'::character varying])::text[]))),
    CONSTRAINT product_attributes_required_check CHECK ((is_required = ANY (ARRAY['Y'::bpchar, 'N'::bpchar])))
);


--
-- Name: product_bundle_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.product_bundle_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: product_bundle_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.product_bundle_items (
    bundle_item_id bigint NOT NULL,
    bundle_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity integer NOT NULL,
    CONSTRAINT product_bundle_items_quantity_check CHECK (((quantity >= 1) AND (quantity <= 99)))
);


--
-- Name: product_bundle_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.product_bundle_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: product_bundles; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.product_bundles (
    bundle_id bigint NOT NULL,
    bundle_name character varying(200) NOT NULL,
    description character varying(2000),
    price numeric(19,2) NOT NULL,
    is_active character(1) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT product_bundles_active_check CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT product_bundles_price_check CHECK ((price >= (0)::numeric))
);


--
-- Name: product_image_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.product_image_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: product_images; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.product_images (
    image_id bigint NOT NULL,
    product_id bigint NOT NULL,
    image_url character varying(1000) NOT NULL,
    alt_text character varying(250) NOT NULL,
    sort_order integer NOT NULL,
    is_primary character(1) NOT NULL,
    CONSTRAINT product_images_primary_check CHECK ((is_primary = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT product_images_sort_order_check CHECK ((sort_order >= 0))
);


--
-- Name: products; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.products (
    product_id bigint NOT NULL,
    sku character varying(50) NOT NULL,
    name character varying(200) NOT NULL,
    description character varying(1000),
    price numeric(10,2) NOT NULL,
    is_active character(1) DEFAULT 'Y'::bpchar NOT NULL,
    created_at timestamp without time zone,
    updated_at timestamp without time zone,
    category_id bigint,
    CONSTRAINT products_is_active_check CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT products_price_check CHECK ((price >= (0)::numeric))
);


--
-- Name: product_sales_mv; Type: VIEW; Schema: ecomm; Owner: -
--

CREATE VIEW ecomm.product_sales_mv AS
 SELECT p.product_id,
    (p.name)::text AS product_name,
    p.category_id,
    (round(COALESCE(s.units_sold, (0)::numeric)))::bigint AS units_sold,
    COALESCE(s.order_count, (0)::bigint) AS order_count,
    COALESCE(s.gross_revenue, (0)::numeric) AS gross_revenue,
    COALESCE(s.gross_revenue, (0)::numeric) AS net_revenue,
    COALESCE((s.gross_revenue / NULLIF(s.units_sold, (0)::numeric)), (0)::numeric) AS average_unit_price,
    (s.last_sold_at)::timestamp with time zone AS last_sold_at
   FROM (ecomm.products p
     LEFT JOIN ( SELECT oi.product_id,
            sum(oi.quantity) AS units_sold,
            count(DISTINCT o.order_id) AS order_count,
            sum((oi.quantity * oi.unit_price)) AS gross_revenue,
            max(o.order_date) AS last_sold_at
           FROM (ecomm.order_items oi
             JOIN ecomm.orders o ON ((o.order_id = oi.order_id)))
          WHERE ((o.status)::text <> 'CANCELLED'::text)
          GROUP BY oi.product_id) s ON ((s.product_id = p.product_id)));


--
-- Name: product_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.product_seq
    START WITH 7
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: promotion_rule_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.promotion_rule_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: promotion_rules; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.promotion_rules (
    promotion_rule_id bigint NOT NULL,
    promotion_id bigint NOT NULL,
    rule_type character varying(30) NOT NULL,
    rule_operator character varying(30) NOT NULL,
    rule_value character varying(500) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    CONSTRAINT promotion_rules_operator_check CHECK (((rule_operator)::text = ANY ((ARRAY['EQUALS'::character varying, 'NOT_EQUALS'::character varying, 'GREATER_THAN'::character varying, 'GREATER_THAN_OR_EQUAL'::character varying, 'LESS_THAN'::character varying, 'IN'::character varying])::text[]))),
    CONSTRAINT promotion_rules_type_check CHECK (((rule_type)::text = ANY ((ARRAY['MINIMUM_SUBTOTAL'::character varying, 'MINIMUM_QUANTITY'::character varying, 'PRODUCT'::character varying, 'CUSTOMER_SEGMENT'::character varying, 'FIRST_ORDER'::character varying])::text[])))
);


--
-- Name: promotion_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.promotion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: promotions; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.promotions (
    promotion_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    description character varying(500),
    discount_type character varying(30) NOT NULL,
    discount_value numeric(12,2) NOT NULL,
    valid_from timestamp with time zone NOT NULL,
    valid_to timestamp with time zone NOT NULL,
    is_active character(1) NOT NULL,
    priority integer NOT NULL,
    usage_limit bigint,
    usage_count bigint NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT promotions_active_check CHECK ((is_active = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT promotions_discount_type_check CHECK (((discount_type)::text = ANY ((ARRAY['PERCENTAGE'::character varying, 'FIXED_AMOUNT'::character varying])::text[]))),
    CONSTRAINT promotions_discount_value_check CHECK (((discount_value >= (0)::numeric) AND (((discount_type)::text <> 'PERCENTAGE'::text) OR (discount_value <= (100)::numeric)))),
    CONSTRAINT promotions_usage_check CHECK (((usage_count >= 0) AND ((usage_limit IS NULL) OR (usage_limit >= usage_count)))),
    CONSTRAINT promotions_window_check CHECK ((valid_to > valid_from))
);


--
-- Name: purchase_order_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.purchase_order_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: purchase_order_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.purchase_order_items (
    purchase_order_item_id bigint NOT NULL,
    purchase_order_id bigint NOT NULL,
    supplier_product_id bigint NOT NULL,
    product_id bigint NOT NULL,
    ordered_quantity integer NOT NULL,
    received_quantity integer NOT NULL,
    unit_cost numeric(19,2) NOT NULL,
    line_total numeric(19,2) NOT NULL,
    CONSTRAINT purchase_order_items_amount_check CHECK (((unit_cost > (0)::numeric) AND (line_total = (unit_cost * (ordered_quantity)::numeric)))),
    CONSTRAINT purchase_order_items_quantity_check CHECK (((ordered_quantity > 0) AND (received_quantity >= 0) AND (received_quantity <= ordered_quantity)))
);


--
-- Name: purchase_order_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.purchase_order_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: purchase_orders; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.purchase_orders (
    purchase_order_id bigint NOT NULL,
    po_number character varying(50) NOT NULL,
    supplier_id bigint NOT NULL,
    warehouse_id bigint NOT NULL,
    purchase_order_status character varying(30) NOT NULL,
    order_date date NOT NULL,
    expected_date date NOT NULL,
    subtotal numeric(19,2) NOT NULL,
    tax_amount numeric(19,2) NOT NULL,
    shipping_amount numeric(19,2) NOT NULL,
    total_amount numeric(19,2) NOT NULL,
    created_by character varying(200) NOT NULL,
    approved_by character varying(200),
    approved_at timestamp with time zone,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT purchase_orders_amount_check CHECK (((subtotal >= (0)::numeric) AND (tax_amount >= (0)::numeric) AND (shipping_amount >= (0)::numeric) AND (total_amount = ((subtotal + tax_amount) + shipping_amount)))),
    CONSTRAINT purchase_orders_date_check CHECK ((expected_date >= order_date)),
    CONSTRAINT purchase_orders_status_check CHECK (((purchase_order_status)::text = ANY ((ARRAY['DRAFT'::character varying, 'SUBMITTED'::character varying, 'APPROVED'::character varying, 'PARTIALLY_RECEIVED'::character varying, 'RECEIVED'::character varying, 'CLOSED'::character varying, 'CANCELLED'::character varying])::text[])))
);


--
-- Name: refund_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.refund_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: refunds; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.refunds (
    refund_id bigint NOT NULL,
    payment_id bigint NOT NULL,
    amount numeric(19,2) NOT NULL,
    reason character varying(500) NOT NULL,
    refund_status character varying(30) NOT NULL,
    processor_refund_id character varying(150),
    idempotency_key character varying(100) NOT NULL,
    requested_at timestamp with time zone NOT NULL,
    processed_at timestamp with time zone,
    CONSTRAINT refunds_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT refunds_status_check CHECK (((refund_status)::text = ANY ((ARRAY['PENDING'::character varying, 'APPROVED'::character varying, 'PROCESSING'::character varying, 'COMPLETED'::character varying, 'REJECTED'::character varying, 'FAILED'::character varying, 'CANCELLED'::character varying])::text[])))
);


--
-- Name: region_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.region_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: regions; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.regions (
    region_id bigint NOT NULL,
    region_name character varying(100) NOT NULL
);


--
-- Name: return_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.return_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: return_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.return_items (
    return_item_id bigint NOT NULL,
    return_request_id bigint NOT NULL,
    order_item_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity integer NOT NULL,
    item_condition character varying(200),
    disposition character varying(30) NOT NULL,
    refund_amount numeric(19,2),
    CONSTRAINT return_items_disposition_check CHECK (((disposition)::text = ANY ((ARRAY['PENDING'::character varying, 'RESTOCK'::character varying, 'REFURBISH'::character varying, 'RETURN_TO_VENDOR'::character varying, 'SCRAP'::character varying, 'REJECTED'::character varying])::text[]))),
    CONSTRAINT return_items_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT return_items_refund_check CHECK (((refund_amount IS NULL) OR (refund_amount >= (0)::numeric)))
);


--
-- Name: return_requests; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.return_requests (
    return_request_id bigint NOT NULL,
    order_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    return_reason character varying(40) NOT NULL,
    return_status character varying(30) NOT NULL,
    authorization_code character varying(100),
    customer_notes character varying(2000),
    requested_at timestamp with time zone NOT NULL,
    authorized_at timestamp with time zone,
    received_at timestamp with time zone,
    completed_at timestamp with time zone,
    CONSTRAINT return_requests_reason_check CHECK (((return_reason)::text = ANY ((ARRAY['DAMAGED'::character varying, 'DEFECTIVE'::character varying, 'WRONG_ITEM'::character varying, 'NOT_AS_DESCRIBED'::character varying, 'NO_LONGER_NEEDED'::character varying, 'OTHER'::character varying])::text[]))),
    CONSTRAINT return_requests_status_check CHECK (((return_status)::text = ANY ((ARRAY['REQUESTED'::character varying, 'AUTHORIZED'::character varying, 'IN_TRANSIT'::character varying, 'RECEIVED'::character varying, 'INSPECTED'::character varying, 'COMPLETED'::character varying, 'REJECTED'::character varying, 'CANCELLED'::character varying])::text[])))
);


--
-- Name: return_request_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.return_request_seq
    START WITH 43021
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: return_request_seq; Type: SEQUENCE OWNED BY; Schema: ecomm; Owner: -
--

ALTER SEQUENCE ecomm.return_request_seq OWNED BY ecomm.return_requests.return_request_id;


--
-- Name: shipment_item_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.shipment_item_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: shipment_items; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.shipment_items (
    shipment_item_id bigint NOT NULL,
    shipment_id bigint NOT NULL,
    order_item_id bigint NOT NULL,
    product_id bigint NOT NULL,
    quantity integer NOT NULL,
    CONSTRAINT shipment_items_quantity_check CHECK ((quantity > 0))
);


--
-- Name: shipment_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.shipment_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: shipments; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.shipments (
    shipment_id bigint NOT NULL,
    order_id bigint NOT NULL,
    warehouse_id bigint NOT NULL,
    carrier_code character varying(40) NOT NULL,
    service_level character varying(50) NOT NULL,
    tracking_number character varying(100),
    shipment_status character varying(30) NOT NULL,
    shipped_at timestamp with time zone,
    estimated_delivery_at timestamp with time zone,
    delivered_at timestamp with time zone,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT shipments_status_check CHECK (((shipment_status)::text = ANY ((ARRAY['PENDING'::character varying, 'READY'::character varying, 'SHIPPED'::character varying, 'IN_TRANSIT'::character varying, 'DELIVERED'::character varying, 'EXCEPTION'::character varying, 'CANCELLED'::character varying])::text[])))
);


--
-- Name: shopping_cart_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.shopping_cart_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: shopping_carts; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.shopping_carts (
    cart_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    status character varying(20) NOT NULL,
    coupon_code character varying(50),
    expires_at timestamp with time zone NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT shopping_carts_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'CHECKED_OUT'::character varying, 'ABANDONED'::character varying, 'EXPIRED'::character varying])::text[])))
);


--
-- Name: stock_movement_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.stock_movement_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: stock_movements; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.stock_movements (
    movement_id bigint NOT NULL,
    inventory_id bigint NOT NULL,
    movement_type character varying(30) NOT NULL,
    quantity numeric NOT NULL,
    reference_type character varying(30),
    reference_id bigint,
    reason character varying(500),
    performed_by character varying(100) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    CONSTRAINT stock_movements_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT stock_movements_type_check CHECK (((movement_type)::text = ANY ((ARRAY['RECEIPT'::character varying, 'ADJUSTMENT_INCREASE'::character varying, 'ADJUSTMENT_DECREASE'::character varying, 'RESERVATION'::character varying, 'RELEASE'::character varying, 'SALE'::character varying, 'RETURN'::character varying, 'TRANSFER'::character varying])::text[])))
);


--
-- Name: supplier_product_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.supplier_product_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: supplier_products; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.supplier_products (
    supplier_product_id bigint NOT NULL,
    supplier_id bigint NOT NULL,
    product_id bigint NOT NULL,
    supplier_sku character varying(100) NOT NULL,
    unit_cost numeric(19,2) NOT NULL,
    minimum_order_quantity integer NOT NULL,
    lead_time_days integer NOT NULL,
    active_flag character(1) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT supplier_products_active_check CHECK ((active_flag = ANY (ARRAY['Y'::bpchar, 'N'::bpchar]))),
    CONSTRAINT supplier_products_cost_check CHECK ((unit_cost > (0)::numeric)),
    CONSTRAINT supplier_products_lead_time_check CHECK ((lead_time_days >= 0)),
    CONSTRAINT supplier_products_quantity_check CHECK ((minimum_order_quantity > 0))
);


--
-- Name: supplier_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.supplier_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: suppliers; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.suppliers (
    supplier_id bigint NOT NULL,
    supplier_code character varying(40) NOT NULL,
    supplier_name character varying(200) NOT NULL,
    contact_name character varying(200),
    contact_email character varying(320) NOT NULL,
    contact_phone character varying(40),
    supplier_status character varying(30) NOT NULL,
    lead_time_days integer NOT NULL,
    payment_terms character varying(100) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT suppliers_lead_time_check CHECK ((lead_time_days >= 0)),
    CONSTRAINT suppliers_status_check CHECK (((supplier_status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'ON_HOLD'::character varying, 'INACTIVE'::character varying])::text[])))
);


--
-- Name: warehouse_seq; Type: SEQUENCE; Schema: ecomm; Owner: -
--

CREATE SEQUENCE ecomm.warehouse_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 20;


--
-- Name: warehouses; Type: TABLE; Schema: ecomm; Owner: -
--

CREATE TABLE ecomm.warehouses (
    warehouse_id bigint NOT NULL,
    warehouse_code character varying(30) NOT NULL,
    warehouse_name character varying(100) NOT NULL,
    location character varying(255) NOT NULL,
    capacity integer NOT NULL,
    status character varying(20) NOT NULL,
    created_at timestamp with time zone NOT NULL,
    updated_at timestamp with time zone NOT NULL,
    CONSTRAINT warehouses_capacity_check CHECK ((capacity >= 0)),
    CONSTRAINT warehouses_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'INACTIVE'::character varying, 'MAINTENANCE'::character varying])::text[])))
);


--
-- Data for Name: audit_events; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.audit_events (audit_event_id, event_type, entity_type, entity_id, actor, correlation_id, event_payload, source_ip, occurred_at) FROM stdin;
45001	ORDER_DELIVERED	ORDER	25001	seed-loader	seed-correlation-001	{"seed":true,"row":1,"orderId":25001}	192.0.2.1	2025-01-14 12:00:00+00
45002	ORDER_DELIVERED	ORDER	25002	seed-loader	seed-correlation-002	{"seed":true,"row":2,"orderId":25002}	192.0.2.2	2025-01-13 12:00:00+00
45003	ORDER_DELIVERED	ORDER	25003	seed-loader	seed-correlation-003	{"seed":true,"row":3,"orderId":25003}	192.0.2.3	2025-01-12 12:00:00+00
45004	ORDER_DELIVERED	ORDER	25004	seed-loader	seed-correlation-004	{"seed":true,"row":4,"orderId":25004}	192.0.2.4	2025-01-11 12:00:00+00
45005	ORDER_DELIVERED	ORDER	25005	seed-loader	seed-correlation-005	{"seed":true,"row":5,"orderId":25005}	192.0.2.5	2025-01-10 12:00:00+00
45006	ORDER_DELIVERED	ORDER	25006	seed-loader	seed-correlation-006	{"seed":true,"row":6,"orderId":25006}	192.0.2.6	2025-01-09 12:00:00+00
45007	ORDER_DELIVERED	ORDER	25007	seed-loader	seed-correlation-007	{"seed":true,"row":7,"orderId":25007}	192.0.2.7	2025-01-08 12:00:00+00
45008	ORDER_DELIVERED	ORDER	25008	seed-loader	seed-correlation-008	{"seed":true,"row":8,"orderId":25008}	192.0.2.8	2025-01-07 12:00:00+00
45009	ORDER_DELIVERED	ORDER	25009	seed-loader	seed-correlation-009	{"seed":true,"row":9,"orderId":25009}	192.0.2.9	2025-01-06 12:00:00+00
45010	ORDER_DELIVERED	ORDER	25010	seed-loader	seed-correlation-010	{"seed":true,"row":10,"orderId":25010}	192.0.2.10	2025-01-05 12:00:00+00
45011	ORDER_DELIVERED	ORDER	25011	seed-loader	seed-correlation-011	{"seed":true,"row":11,"orderId":25011}	192.0.2.11	2025-01-04 12:00:00+00
45012	ORDER_DELIVERED	ORDER	25012	seed-loader	seed-correlation-012	{"seed":true,"row":12,"orderId":25012}	192.0.2.12	2025-01-03 12:00:00+00
45013	ORDER_DELIVERED	ORDER	25013	seed-loader	seed-correlation-013	{"seed":true,"row":13,"orderId":25013}	192.0.2.13	2025-01-02 12:00:00+00
45014	ORDER_DELIVERED	ORDER	25014	seed-loader	seed-correlation-014	{"seed":true,"row":14,"orderId":25014}	192.0.2.14	2025-01-01 12:00:00+00
45015	ORDER_DELIVERED	ORDER	25015	seed-loader	seed-correlation-015	{"seed":true,"row":15,"orderId":25015}	192.0.2.15	2024-12-31 12:00:00+00
45016	ORDER_DELIVERED	ORDER	25016	seed-loader	seed-correlation-016	{"seed":true,"row":16,"orderId":25016}	192.0.2.16	2024-12-30 12:00:00+00
45017	ORDER_DELIVERED	ORDER	25017	seed-loader	seed-correlation-017	{"seed":true,"row":17,"orderId":25017}	192.0.2.17	2024-12-29 12:00:00+00
45018	ORDER_DELIVERED	ORDER	25018	seed-loader	seed-correlation-018	{"seed":true,"row":18,"orderId":25018}	192.0.2.18	2024-12-28 12:00:00+00
45019	ORDER_DELIVERED	ORDER	25019	seed-loader	seed-correlation-019	{"seed":true,"row":19,"orderId":25019}	192.0.2.19	2024-12-27 12:00:00+00
45020	ORDER_DELIVERED	ORDER	25020	seed-loader	seed-correlation-020	{"seed":true,"row":20,"orderId":25020}	192.0.2.20	2024-12-26 12:00:00+00
\.


--
-- Data for Name: carrier_events; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.carrier_events (carrier_event_id, shipment_id, event_code, event_description, event_location, event_time, received_at) FROM stdin;
37001	35001	DELIVERED	Generated successful delivery event	Name01 Distribution Center	2025-01-14 12:00:00+00	2025-01-14 12:05:00+00
37002	35002	DELIVERED	Generated successful delivery event	Name02 Distribution Center	2025-01-13 12:00:00+00	2025-01-13 12:05:00+00
37003	35003	DELIVERED	Generated successful delivery event	Name03 Distribution Center	2025-01-12 12:00:00+00	2025-01-12 12:05:00+00
37004	35004	DELIVERED	Generated successful delivery event	Name04 Distribution Center	2025-01-11 12:00:00+00	2025-01-11 12:05:00+00
37005	35005	DELIVERED	Generated successful delivery event	Name05 Distribution Center	2025-01-10 12:00:00+00	2025-01-10 12:05:00+00
37006	35006	DELIVERED	Generated successful delivery event	Name06 Distribution Center	2025-01-09 12:00:00+00	2025-01-09 12:05:00+00
37007	35007	DELIVERED	Generated successful delivery event	Name07 Distribution Center	2025-01-08 12:00:00+00	2025-01-08 12:05:00+00
37008	35008	DELIVERED	Generated successful delivery event	Name08 Distribution Center	2025-01-07 12:00:00+00	2025-01-07 12:05:00+00
37009	35009	DELIVERED	Generated successful delivery event	Name09 Distribution Center	2025-01-06 12:00:00+00	2025-01-06 12:05:00+00
37010	35010	DELIVERED	Generated successful delivery event	Name10 Distribution Center	2025-01-05 12:00:00+00	2025-01-05 12:05:00+00
37011	35011	DELIVERED	Generated successful delivery event	Name11 Distribution Center	2025-01-04 12:00:00+00	2025-01-04 12:05:00+00
37012	35012	DELIVERED	Generated successful delivery event	Name12 Distribution Center	2025-01-03 12:00:00+00	2025-01-03 12:05:00+00
37013	35013	DELIVERED	Generated successful delivery event	Name13 Distribution Center	2025-01-02 12:00:00+00	2025-01-02 12:05:00+00
37014	35014	DELIVERED	Generated successful delivery event	Name14 Distribution Center	2025-01-01 12:00:00+00	2025-01-01 12:05:00+00
37015	35015	DELIVERED	Generated successful delivery event	Name15 Distribution Center	2024-12-31 12:00:00+00	2024-12-31 12:05:00+00
37016	35016	DELIVERED	Generated successful delivery event	Name16 Distribution Center	2024-12-30 12:00:00+00	2024-12-30 12:05:00+00
37017	35017	DELIVERED	Generated successful delivery event	Name17 Distribution Center	2024-12-29 12:00:00+00	2024-12-29 12:05:00+00
37018	35018	DELIVERED	Generated successful delivery event	Name18 Distribution Center	2024-12-28 12:00:00+00	2024-12-28 12:05:00+00
37019	35019	DELIVERED	Generated successful delivery event	Name19 Distribution Center	2024-12-27 12:00:00+00	2024-12-27 12:05:00+00
37020	35020	DELIVERED	Generated successful delivery event	Name20 Distribution Center	2024-12-26 12:00:00+00	2024-12-26 12:05:00+00
\.


--
-- Data for Name: cart_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.cart_items (cart_item_id, cart_id, product_id, quantity, unit_price, unit_discount, created_at, updated_at) FROM stdin;
17001	16001	7001	1.00	67.25	3.36	2025-01-15 11:00:00+00	2025-01-15 12:00:00+00
17002	16002	7002	1.00	84.50	4.23	2025-01-15 10:00:00+00	2025-01-15 12:00:00+00
17003	16003	7003	1.00	101.75	5.09	2025-01-15 09:00:00+00	2025-01-15 12:00:00+00
17004	16004	7004	1.00	119.00	5.95	2025-01-15 08:00:00+00	2025-01-15 12:00:00+00
17005	16005	7005	1.00	136.25	6.81	2025-01-15 07:00:00+00	2025-01-15 12:00:00+00
17006	16006	7006	1.00	153.50	7.68	2025-01-15 06:00:00+00	2025-01-15 12:00:00+00
17007	16007	7007	1.00	170.75	8.54	2025-01-15 05:00:00+00	2025-01-15 12:00:00+00
17008	16008	7008	1.00	188.00	9.40	2025-01-15 04:00:00+00	2025-01-15 12:00:00+00
17009	16009	7009	1.00	205.25	10.26	2025-01-15 03:00:00+00	2025-01-15 12:00:00+00
17010	16010	7010	1.00	222.50	11.13	2025-01-15 02:00:00+00	2025-01-15 12:00:00+00
17011	16011	7011	1.00	239.75	11.99	2025-01-15 01:00:00+00	2025-01-15 12:00:00+00
17012	16012	7012	1.00	257.00	12.85	2025-01-15 00:00:00+00	2025-01-15 12:00:00+00
17013	16013	7013	1.00	274.25	13.71	2025-01-14 23:00:00+00	2025-01-15 12:00:00+00
17014	16014	7014	1.00	291.50	14.58	2025-01-14 22:00:00+00	2025-01-15 12:00:00+00
17015	16015	7015	1.00	308.75	15.44	2025-01-14 21:00:00+00	2025-01-15 12:00:00+00
17016	16016	7016	1.00	326.00	16.30	2025-01-14 20:00:00+00	2025-01-15 12:00:00+00
17017	16017	7017	1.00	343.25	17.16	2025-01-14 19:00:00+00	2025-01-15 12:00:00+00
17018	16018	7018	1.00	360.50	18.03	2025-01-14 18:00:00+00	2025-01-15 12:00:00+00
17019	16019	7019	1.00	377.75	18.89	2025-01-14 17:00:00+00	2025-01-15 12:00:00+00
17020	16020	7020	1.00	395.00	19.75	2025-01-14 16:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: categories; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.categories (category_id, category_name) FROM stdin;
6001	Category 01 Name01
6002	Category 02 Name02
6003	Category 03 Name03
6004	Category 04 Name04
6005	Category 05 Name05
6006	Category 06 Name06
6007	Category 07 Name07
6008	Category 08 Name08
6009	Category 09 Name09
6010	Category 10 Name10
6011	Category 11 Name11
6012	Category 12 Name12
6013	Category 13 Name13
6014	Category 14 Name14
6015	Category 15 Name15
6016	Category 16 Name16
6017	Category 17 Name17
6018	Category 18 Name18
6019	Category 19 Name19
6020	Category 20 Name20
\.


--
-- Data for Name: countries; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.countries (country_id, country_name, region_id) FROM stdin;
AA	Country 01 Name01	1001
AB	Country 02 Name02	1002
AC	Country 03 Name03	1003
AD	Country 04 Name04	1004
AE	Country 05 Name05	1005
AF	Country 06 Name06	1006
AG	Country 07 Name07	1007
AH	Country 08 Name08	1008
AI	Country 09 Name09	1009
AJ	Country 10 Name10	1010
AK	Country 11 Name11	1011
AL	Country 12 Name12	1012
AM	Country 13 Name13	1013
AN	Country 14 Name14	1014
AO	Country 15 Name15	1015
AP	Country 16 Name16	1016
AQ	Country 17 Name17	1017
AR	Country 18 Name18	1018
AS	Country 19 Name19	1019
AT	Country 20 Name20	1020
\.


--
-- Data for Name: coupons; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.coupons (coupon_id, code, promotion_id, valid_from, valid_to, usage_limit, usage_count, per_customer_limit, is_active, created_at, updated_at) FROM stdin;
24001	COUPON-001	22001	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	1	2	Y	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
24002	COUPON-002	22002	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	2	2	Y	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
24003	COUPON-003	22003	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	3	2	Y	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
24004	COUPON-004	22004	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	4	2	Y	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
24005	COUPON-005	22005	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	5	2	Y	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
24006	COUPON-006	22006	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	6	2	Y	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
24007	COUPON-007	22007	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	7	2	Y	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
24008	COUPON-008	22008	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	8	2	Y	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
24009	COUPON-009	22009	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	9	2	Y	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
24010	COUPON-010	22010	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	10	2	Y	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
24011	COUPON-011	22011	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	11	2	Y	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
24012	COUPON-012	22012	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	12	2	Y	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
24013	COUPON-013	22013	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	13	2	Y	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
24014	COUPON-014	22014	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	14	2	Y	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
24015	COUPON-015	22015	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	15	2	Y	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
24016	COUPON-016	22016	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	16	2	Y	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
24017	COUPON-017	22017	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	17	2	Y	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
24018	COUPON-018	22018	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	18	2	Y	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
24019	COUPON-019	22019	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	19	2	Y	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
24020	COUPON-020	22020	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	100	20	2	Y	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: customer_addresses; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.customer_addresses (address_id, customer_id, address_type, label, street, city, state, zip, country_code, is_default, created_at, updated_at) FROM stdin;
14001	5001	SHIPPING	Primary Address 1	137 Name01 Road	Name01	Name01	10037	AA	Y	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
14002	5002	SHIPPING	Primary Address 2	174 Name02 Road	Name02	Name02	10074	AB	Y	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
14003	5003	SHIPPING	Primary Address 3	211 Name03 Road	Name03	Name03	10111	AC	Y	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
14004	5004	SHIPPING	Primary Address 4	248 Name04 Road	Name04	Name04	10148	AD	Y	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
14005	5005	SHIPPING	Primary Address 5	285 Name05 Road	Name05	Name05	10185	AE	Y	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
14006	5006	SHIPPING	Primary Address 6	322 Name06 Road	Name06	Name06	10222	AF	Y	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
14007	5007	SHIPPING	Primary Address 7	359 Name07 Road	Name07	Name07	10259	AG	Y	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
14008	5008	SHIPPING	Primary Address 8	396 Name08 Road	Name08	Name08	10296	AH	Y	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
14009	5009	SHIPPING	Primary Address 9	433 Name09 Road	Name09	Name09	10333	AI	Y	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
14010	5010	SHIPPING	Primary Address 10	470 Name10 Road	Name10	Name10	10370	AJ	Y	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
14011	5011	SHIPPING	Primary Address 11	507 Name11 Road	Name11	Name11	10407	AK	Y	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
14012	5012	SHIPPING	Primary Address 12	544 Name12 Road	Name12	Name12	10444	AL	Y	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
14013	5013	SHIPPING	Primary Address 13	581 Name13 Road	Name13	Name13	10481	AM	Y	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
14014	5014	SHIPPING	Primary Address 14	618 Name14 Road	Name14	Name14	10518	AN	Y	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
14015	5015	SHIPPING	Primary Address 15	655 Name15 Road	Name15	Name15	10555	AO	Y	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
14016	5016	SHIPPING	Primary Address 16	692 Name16 Road	Name16	Name16	10592	AP	Y	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
14017	5017	SHIPPING	Primary Address 17	729 Name17 Road	Name17	Name17	10629	AQ	Y	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
14018	5018	SHIPPING	Primary Address 18	766 Name18 Road	Name18	Name18	10666	AR	Y	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
14019	5019	SHIPPING	Primary Address 19	803 Name19 Road	Name19	Name19	10703	AS	Y	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
14020	5020	SHIPPING	Primary Address 20	840 Name20 Road	Name20	Name20	10740	AT	Y	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: customer_preferences; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.customer_preferences (preference_id, customer_id, preference_key, preference_value, created_at, updated_at) FROM stdin;
15001	5001	preferred_channel	SMS	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
15002	5002	preferred_channel	PUSH	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
15003	5003	preferred_channel	EMAIL	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
15004	5004	preferred_channel	SMS	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
15005	5005	preferred_channel	PUSH	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
15006	5006	preferred_channel	EMAIL	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
15007	5007	preferred_channel	SMS	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
15008	5008	preferred_channel	PUSH	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
15009	5009	preferred_channel	EMAIL	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
15010	5010	preferred_channel	SMS	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
15011	5011	preferred_channel	PUSH	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
15012	5012	preferred_channel	EMAIL	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
15013	5013	preferred_channel	SMS	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
15014	5014	preferred_channel	PUSH	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
15015	5015	preferred_channel	EMAIL	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
15016	5016	preferred_channel	SMS	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
15017	5017	preferred_channel	PUSH	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
15018	5018	preferred_channel	EMAIL	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
15019	5019	preferred_channel	SMS	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
15020	5020	preferred_channel	PUSH	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: customers; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.customers (customer_id, name, email, home_address_street, home_address_city, home_address_zip, created_at, updated_at, is_active) FROM stdin;
5001	Name01 Name01	customer01.000001@example.test	137 Name01 Street	Name01	10037	2025-01-12 12:00:00	2025-01-14 12:00:00	Y
5002	Name02 Name02	customer02.000002@example.test	174 Name02 Street	Name02	10074	2025-01-09 12:00:00	2025-01-13 12:00:00	Y
5003	Name03 Name03	customer03.000003@example.test	211 Name03 Street	Name03	10111	2025-01-06 12:00:00	2025-01-12 12:00:00	Y
5004	Name04 Name04	customer04.000004@example.test	248 Name04 Street	Name04	10148	2025-01-03 12:00:00	2025-01-11 12:00:00	Y
5005	Name05 Name05	customer05.000005@example.test	285 Name05 Street	Name05	10185	2024-12-31 12:00:00	2025-01-10 12:00:00	Y
5006	Name06 Name06	customer06.000006@example.test	322 Name06 Street	Name06	10222	2024-12-28 12:00:00	2025-01-09 12:00:00	Y
5007	Name07 Name07	customer07.000007@example.test	359 Name07 Street	Name07	10259	2024-12-25 12:00:00	2025-01-08 12:00:00	Y
5008	Name08 Name08	customer08.000008@example.test	396 Name08 Street	Name08	10296	2024-12-22 12:00:00	2025-01-07 12:00:00	Y
5009	Name09 Name09	customer09.000009@example.test	433 Name09 Street	Name09	10333	2024-12-19 12:00:00	2025-01-06 12:00:00	Y
5010	Name10 Name10	customer10.000010@example.test	470 Name10 Street	Name10	10370	2024-12-16 12:00:00	2025-01-05 12:00:00	Y
5011	Name11 Name11	customer11.000011@example.test	507 Name11 Street	Name11	10407	2024-12-13 12:00:00	2025-01-04 12:00:00	Y
5012	Name12 Name12	customer12.000012@example.test	544 Name12 Street	Name12	10444	2024-12-10 12:00:00	2025-01-03 12:00:00	Y
5013	Name13 Name13	customer13.000013@example.test	581 Name13 Street	Name13	10481	2024-12-07 12:00:00	2025-01-02 12:00:00	Y
5014	Name14 Name14	customer14.000014@example.test	618 Name14 Street	Name14	10518	2024-12-04 12:00:00	2025-01-01 12:00:00	Y
5015	Name15 Name15	customer15.000015@example.test	655 Name15 Street	Name15	10555	2024-12-01 12:00:00	2024-12-31 12:00:00	Y
5016	Name16 Name16	customer16.000016@example.test	692 Name16 Street	Name16	10592	2024-11-28 12:00:00	2024-12-30 12:00:00	Y
5017	Name17 Name17	customer17.000017@example.test	729 Name17 Street	Name17	10629	2024-11-25 12:00:00	2024-12-29 12:00:00	Y
5018	Name18 Name18	customer18.000018@example.test	766 Name18 Street	Name18	10666	2024-11-22 12:00:00	2024-12-28 12:00:00	Y
5019	Name19 Name19	customer19.000019@example.test	803 Name19 Street	Name19	10703	2024-11-19 12:00:00	2024-12-27 12:00:00	Y
5020	Name20 Name20	customer20.000020@example.test	840 Name20 Street	Name20	10740	2024-11-16 12:00:00	2024-12-26 12:00:00	Y
\.


--
-- Data for Name: departments; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.departments (department_id, department_name, manager_id, location_id) FROM stdin;
3001	Department 01 Name01	4001	2001
3002	Department 02 Name02	4002	2002
3003	Department 03 Name03	4003	2003
3004	Department 04 Name04	4004	2004
3005	Department 05 Name05	4005	2005
3006	Department 06 Name06	4006	2006
3007	Department 07 Name07	4007	2007
3008	Department 08 Name08	4008	2008
3009	Department 09 Name09	4009	2009
3010	Department 10 Name10	4010	2010
3011	Department 11 Name11	4011	2011
3012	Department 12 Name12	4012	2012
3013	Department 13 Name13	4013	2013
3014	Department 14 Name14	4014	2014
3015	Department 15 Name15	4015	2015
3016	Department 16 Name16	4016	2016
3017	Department 17 Name17	4017	2017
3018	Department 18 Name18	4018	2018
3019	Department 19 Name19	4019	2019
3020	Department 20 Name20	4020	2020
\.


--
-- Data for Name: employees; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.employees (employee_id, first_name, last_name, email, phone_number, hire_date, job_id, salary, commission_pct, manager_id, department_id) FROM stdin;
4001	Name01	Name01	emp01@example.test	+1-555-1001	2024-11-09	JOB01	61500.00	0.05	\N	3001
4002	Name02	Name02	emp02@example.test	+1-555-1002	2024-10-03	JOB02	63000.00	0.05	4001	3002
4003	Name03	Name03	emp03@example.test	+1-555-1003	2024-08-27	JOB03	64500.00	0.05	4002	3003
4004	Name04	Name04	emp04@example.test	+1-555-1004	2024-07-21	JOB04	66000.00	0.05	4003	3004
4005	Name05	Name05	emp05@example.test	+1-555-1005	2024-06-14	JOB05	67500.00	0.05	4004	3005
4006	Name06	Name06	emp06@example.test	+1-555-1006	2024-05-08	JOB06	69000.00	0.05	4005	3006
4007	Name07	Name07	emp07@example.test	+1-555-1007	2024-04-01	JOB07	70500.00	0.05	4006	3007
4008	Name08	Name08	emp08@example.test	+1-555-1008	2024-02-24	JOB08	72000.00	0.05	4007	3008
4009	Name09	Name09	emp09@example.test	+1-555-1009	2024-01-18	JOB09	73500.00	0.05	4008	3009
4010	Name10	Name10	emp10@example.test	+1-555-1010	2023-12-12	JOB10	75000.00	0.05	4009	3010
4011	Name11	Name11	emp11@example.test	+1-555-1011	2023-11-05	JOB11	76500.00	0.05	4010	3011
4012	Name12	Name12	emp12@example.test	+1-555-1012	2023-09-29	JOB12	78000.00	0.05	4011	3012
4013	Name13	Name13	emp13@example.test	+1-555-1013	2023-08-23	JOB13	79500.00	0.05	4012	3013
4014	Name14	Name14	emp14@example.test	+1-555-1014	2023-07-17	JOB14	81000.00	0.05	4013	3014
4015	Name15	Name15	emp15@example.test	+1-555-1015	2023-06-10	JOB15	82500.00	0.05	4014	3015
4016	Name16	Name16	emp16@example.test	+1-555-1016	2023-05-04	JOB16	84000.00	0.05	4015	3016
4017	Name17	Name17	emp17@example.test	+1-555-1017	2023-03-28	JOB17	85500.00	0.05	4016	3017
4018	Name18	Name18	emp18@example.test	+1-555-1018	2023-02-19	JOB18	87000.00	0.05	4017	3018
4019	Name19	Name19	emp19@example.test	+1-555-1019	2023-01-13	JOB19	88500.00	0.05	4018	3019
4020	Name20	Name20	emp20@example.test	+1-555-1020	2022-12-07	JOB20	90000.00	0.05	4019	3020
\.


--
-- Data for Name: fraud_review_queue; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.fraud_review_queue (fraud_review_id, payment_id, order_id, customer_id, risk_score, risk_reason, review_status, queued_at, reviewed_at, reviewed_by, review_notes) FROM stdin;
\.


--
-- Data for Name: goods_receipts; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.goods_receipts (goods_receipt_id, purchase_order_id, purchase_order_item_id, product_id, received_quantity, rejected_quantity, receipt_reference, received_by, received_at, notes) FROM stdin;
42001	40001	41001	7001	5	0	RECEIPT-0001	receiver-01	2025-01-14 12:00:00+00	Generated partial receipt
42002	40002	41002	7002	5	0	RECEIPT-0002	receiver-02	2025-01-13 12:00:00+00	Generated partial receipt
42003	40003	41003	7003	5	0	RECEIPT-0003	receiver-03	2025-01-12 12:00:00+00	Generated partial receipt
42004	40004	41004	7004	5	0	RECEIPT-0004	receiver-04	2025-01-11 12:00:00+00	Generated partial receipt
42005	40005	41005	7005	5	0	RECEIPT-0005	receiver-05	2025-01-10 12:00:00+00	Generated partial receipt
42006	40006	41006	7006	5	0	RECEIPT-0006	receiver-06	2025-01-09 12:00:00+00	Generated partial receipt
42007	40007	41007	7007	5	0	RECEIPT-0007	receiver-07	2025-01-08 12:00:00+00	Generated partial receipt
42008	40008	41008	7008	5	0	RECEIPT-0008	receiver-08	2025-01-07 12:00:00+00	Generated partial receipt
42009	40009	41009	7009	5	0	RECEIPT-0009	receiver-09	2025-01-06 12:00:00+00	Generated partial receipt
42010	40010	41010	7010	5	0	RECEIPT-0010	receiver-10	2025-01-05 12:00:00+00	Generated partial receipt
42011	40011	41011	7011	5	0	RECEIPT-0011	receiver-11	2025-01-04 12:00:00+00	Generated partial receipt
42012	40012	41012	7012	5	0	RECEIPT-0012	receiver-12	2025-01-03 12:00:00+00	Generated partial receipt
42013	40013	41013	7013	5	0	RECEIPT-0013	receiver-13	2025-01-02 12:00:00+00	Generated partial receipt
42014	40014	41014	7014	5	0	RECEIPT-0014	receiver-14	2025-01-01 12:00:00+00	Generated partial receipt
42015	40015	41015	7015	5	0	RECEIPT-0015	receiver-15	2024-12-31 12:00:00+00	Generated partial receipt
42016	40016	41016	7016	5	0	RECEIPT-0016	receiver-16	2024-12-30 12:00:00+00	Generated partial receipt
42017	40017	41017	7017	5	0	RECEIPT-0017	receiver-17	2024-12-29 12:00:00+00	Generated partial receipt
42018	40018	41018	7018	5	0	RECEIPT-0018	receiver-18	2024-12-28 12:00:00+00	Generated partial receipt
42019	40019	41019	7019	5	0	RECEIPT-0019	receiver-19	2024-12-27 12:00:00+00	Generated partial receipt
42020	40020	41020	7020	5	0	RECEIPT-0020	receiver-20	2024-12-26 12:00:00+00	Generated partial receipt
\.


--
-- Data for Name: inventory; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.inventory (inventory_id, product_id, quantity_on_hand, quantity_reserved, reorder_level, maximum_stock, location, last_updated, created_at) FROM stdin;
8001	7001	101.00	0.00	20.00	500.00	BIN-001	2025-01-15 12:00:00	2025-01-14 12:00:00
8002	7002	102.00	0.00	20.00	500.00	BIN-002	2025-01-15 12:00:00	2025-01-13 12:00:00
8003	7003	103.00	0.00	20.00	500.00	BIN-003	2025-01-15 12:00:00	2025-01-12 12:00:00
8004	7004	104.00	0.00	20.00	500.00	BIN-004	2025-01-15 12:00:00	2025-01-11 12:00:00
8005	7005	105.00	0.00	20.00	500.00	BIN-005	2025-01-15 12:00:00	2025-01-10 12:00:00
8006	7006	106.00	0.00	20.00	500.00	BIN-006	2025-01-15 12:00:00	2025-01-09 12:00:00
8007	7007	107.00	0.00	20.00	500.00	BIN-007	2025-01-15 12:00:00	2025-01-08 12:00:00
8008	7008	108.00	0.00	20.00	500.00	BIN-008	2025-01-15 12:00:00	2025-01-07 12:00:00
8009	7009	109.00	0.00	20.00	500.00	BIN-009	2025-01-15 12:00:00	2025-01-06 12:00:00
8010	7010	110.00	0.00	20.00	500.00	BIN-010	2025-01-15 12:00:00	2025-01-05 12:00:00
8011	7011	111.00	0.00	20.00	500.00	BIN-011	2025-01-15 12:00:00	2025-01-04 12:00:00
8012	7012	112.00	0.00	20.00	500.00	BIN-012	2025-01-15 12:00:00	2025-01-03 12:00:00
8013	7013	113.00	0.00	20.00	500.00	BIN-013	2025-01-15 12:00:00	2025-01-02 12:00:00
8014	7014	114.00	0.00	20.00	500.00	BIN-014	2025-01-15 12:00:00	2025-01-01 12:00:00
8015	7015	115.00	0.00	20.00	500.00	BIN-015	2025-01-15 12:00:00	2024-12-31 12:00:00
8016	7016	116.00	0.00	20.00	500.00	BIN-016	2025-01-15 12:00:00	2024-12-30 12:00:00
8017	7017	117.00	0.00	20.00	500.00	BIN-017	2025-01-15 12:00:00	2024-12-29 12:00:00
8018	7018	118.00	0.00	20.00	500.00	BIN-018	2025-01-15 12:00:00	2024-12-28 12:00:00
8019	7019	119.00	0.00	20.00	500.00	BIN-019	2025-01-15 12:00:00	2024-12-27 12:00:00
8020	7020	120.00	0.00	20.00	500.00	BIN-020	2025-01-15 12:00:00	2024-12-26 12:00:00
\.


--
-- Data for Name: inventory_audit_log; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.inventory_audit_log (audit_id, inventory_id, operation, old_quantity_on_hand, new_quantity_on_hand, old_quantity_reserved, new_quantity_reserved, changed_by, changed_at) FROM stdin;
46001	8001	INSERT	\N	101	\N	0	seed-loader	2025-01-15 12:00:00+00
46002	8002	INSERT	\N	102	\N	0	seed-loader	2025-01-15 12:00:00+00
46003	8003	INSERT	\N	103	\N	0	seed-loader	2025-01-15 12:00:00+00
46004	8004	INSERT	\N	104	\N	0	seed-loader	2025-01-15 12:00:00+00
46005	8005	INSERT	\N	105	\N	0	seed-loader	2025-01-15 12:00:00+00
46006	8006	INSERT	\N	106	\N	0	seed-loader	2025-01-15 12:00:00+00
46007	8007	INSERT	\N	107	\N	0	seed-loader	2025-01-15 12:00:00+00
46008	8008	INSERT	\N	108	\N	0	seed-loader	2025-01-15 12:00:00+00
46009	8009	INSERT	\N	109	\N	0	seed-loader	2025-01-15 12:00:00+00
46010	8010	INSERT	\N	110	\N	0	seed-loader	2025-01-15 12:00:00+00
46011	8011	INSERT	\N	111	\N	0	seed-loader	2025-01-15 12:00:00+00
46012	8012	INSERT	\N	112	\N	0	seed-loader	2025-01-15 12:00:00+00
46013	8013	INSERT	\N	113	\N	0	seed-loader	2025-01-15 12:00:00+00
46014	8014	INSERT	\N	114	\N	0	seed-loader	2025-01-15 12:00:00+00
46015	8015	INSERT	\N	115	\N	0	seed-loader	2025-01-15 12:00:00+00
46016	8016	INSERT	\N	116	\N	0	seed-loader	2025-01-15 12:00:00+00
46017	8017	INSERT	\N	117	\N	0	seed-loader	2025-01-15 12:00:00+00
46018	8018	INSERT	\N	118	\N	0	seed-loader	2025-01-15 12:00:00+00
46019	8019	INSERT	\N	119	\N	0	seed-loader	2025-01-15 12:00:00+00
46020	8020	INSERT	\N	120	\N	0	seed-loader	2025-01-15 12:00:00+00
\.


--
-- Data for Name: inventory_reservations; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.inventory_reservations (reservation_id, inventory_id, order_id, quantity, status, expires_at, created_at, released_at) FROM stdin;
32001	8001	25001	2	CONSUMED	2024-12-20 12:00:00+00	2024-12-14 12:00:00+00	2024-12-15 12:00:00+00
32002	8002	25002	3	CONSUMED	2024-12-19 12:00:00+00	2024-12-13 12:00:00+00	2024-12-14 12:00:00+00
32003	8003	25003	4	CONSUMED	2024-12-18 12:00:00+00	2024-12-12 12:00:00+00	2024-12-13 12:00:00+00
32004	8004	25004	1	CONSUMED	2024-12-17 12:00:00+00	2024-12-11 12:00:00+00	2024-12-12 12:00:00+00
32005	8005	25005	2	CONSUMED	2024-12-16 12:00:00+00	2024-12-10 12:00:00+00	2024-12-11 12:00:00+00
32006	8006	25006	3	CONSUMED	2024-12-15 12:00:00+00	2024-12-09 12:00:00+00	2024-12-10 12:00:00+00
32007	8007	25007	4	CONSUMED	2024-12-14 12:00:00+00	2024-12-08 12:00:00+00	2024-12-09 12:00:00+00
32008	8008	25008	1	CONSUMED	2024-12-13 12:00:00+00	2024-12-07 12:00:00+00	2024-12-08 12:00:00+00
32009	8009	25009	2	CONSUMED	2024-12-12 12:00:00+00	2024-12-06 12:00:00+00	2024-12-07 12:00:00+00
32010	8010	25010	3	CONSUMED	2024-12-11 12:00:00+00	2024-12-05 12:00:00+00	2024-12-06 12:00:00+00
32011	8011	25011	4	CONSUMED	2024-12-10 12:00:00+00	2024-12-04 12:00:00+00	2024-12-05 12:00:00+00
32012	8012	25012	1	CONSUMED	2024-12-09 12:00:00+00	2024-12-03 12:00:00+00	2024-12-04 12:00:00+00
32013	8013	25013	2	CONSUMED	2024-12-08 12:00:00+00	2024-12-02 12:00:00+00	2024-12-03 12:00:00+00
32014	8014	25014	3	CONSUMED	2024-12-07 12:00:00+00	2024-12-01 12:00:00+00	2024-12-02 12:00:00+00
32015	8015	25015	4	CONSUMED	2024-12-06 12:00:00+00	2024-11-30 12:00:00+00	2024-12-01 12:00:00+00
32016	8016	25016	1	CONSUMED	2024-12-05 12:00:00+00	2024-11-29 12:00:00+00	2024-11-30 12:00:00+00
32017	8017	25017	2	CONSUMED	2024-12-04 12:00:00+00	2024-11-28 12:00:00+00	2024-11-29 12:00:00+00
32018	8018	25018	3	CONSUMED	2024-12-03 12:00:00+00	2024-11-27 12:00:00+00	2024-11-28 12:00:00+00
32019	8019	25019	4	CONSUMED	2024-12-02 12:00:00+00	2024-11-26 12:00:00+00	2024-11-27 12:00:00+00
32020	8020	25020	1	CONSUMED	2024-12-01 12:00:00+00	2024-11-25 12:00:00+00	2024-11-26 12:00:00+00
\.


--
-- Data for Name: jobs; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.jobs (job_id, job_title, min_salary, max_salary) FROM stdin;
JOB01	Role 01 Name01	41000.00	122000.00
JOB02	Role 02 Name02	42000.00	124000.00
JOB03	Role 03 Name03	43000.00	126000.00
JOB04	Role 04 Name04	44000.00	128000.00
JOB05	Role 05 Name05	45000.00	130000.00
JOB06	Role 06 Name06	46000.00	132000.00
JOB07	Role 07 Name07	47000.00	134000.00
JOB08	Role 08 Name08	48000.00	136000.00
JOB09	Role 09 Name09	49000.00	138000.00
JOB10	Role 10 Name10	50000.00	140000.00
JOB11	Role 11 Name11	51000.00	142000.00
JOB12	Role 12 Name12	52000.00	144000.00
JOB13	Role 13 Name13	53000.00	146000.00
JOB14	Role 14 Name14	54000.00	148000.00
JOB15	Role 15 Name15	55000.00	150000.00
JOB16	Role 16 Name16	56000.00	152000.00
JOB17	Role 17 Name17	57000.00	154000.00
JOB18	Role 18 Name18	58000.00	156000.00
JOB19	Role 19 Name19	59000.00	158000.00
JOB20	Role 20 Name20	60000.00	160000.00
\.


--
-- Data for Name: locations; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.locations (location_id, street_address, postal_code, city, state_province, country_id) FROM stdin;
2001	137 Name01 Avenue	10037	Name01	Name01	AA
2002	174 Name02 Avenue	10074	Name02	Name02	AB
2003	211 Name03 Avenue	10111	Name03	Name03	AC
2004	248 Name04 Avenue	10148	Name04	Name04	AD
2005	285 Name05 Avenue	10185	Name05	Name05	AE
2006	322 Name06 Avenue	10222	Name06	Name06	AF
2007	359 Name07 Avenue	10259	Name07	Name07	AG
2008	396 Name08 Avenue	10296	Name08	Name08	AH
2009	433 Name09 Avenue	10333	Name09	Name09	AI
2010	470 Name10 Avenue	10370	Name10	Name10	AJ
2011	507 Name11 Avenue	10407	Name11	Name11	AK
2012	544 Name12 Avenue	10444	Name12	Name12	AL
2013	581 Name13 Avenue	10481	Name13	Name13	AM
2014	618 Name14 Avenue	10518	Name14	Name14	AN
2015	655 Name15 Avenue	10555	Name15	Name15	AO
2016	692 Name16 Avenue	10592	Name16	Name16	AP
2017	729 Name17 Avenue	10629	Name17	Name17	AQ
2018	766 Name18 Avenue	10666	Name18	Name18	AR
2019	803 Name19 Avenue	10703	Name19	Name19	AS
2020	840 Name20 Avenue	10740	Name20	Name20	AT
\.


--
-- Data for Name: loyalty_accounts; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.loyalty_accounts (loyalty_account_id, customer_id, points_balance, tier, created_at, updated_at) FROM stdin;
18001	5001	137	BRONZE	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
18002	5002	174	BRONZE	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
18003	5003	211	BRONZE	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
18004	5004	248	BRONZE	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
18005	5005	285	BRONZE	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
18006	5006	322	BRONZE	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
18007	5007	359	BRONZE	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
18008	5008	396	BRONZE	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
18009	5009	433	BRONZE	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
18010	5010	470	BRONZE	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
18011	5011	507	BRONZE	2024-12-24 12:00:00+00	2025-01-15 12:00:00+00
18012	5012	544	BRONZE	2024-12-22 12:00:00+00	2025-01-15 12:00:00+00
18013	5013	581	BRONZE	2024-12-20 12:00:00+00	2025-01-15 12:00:00+00
18014	5014	618	BRONZE	2024-12-18 12:00:00+00	2025-01-15 12:00:00+00
18015	5015	655	BRONZE	2024-12-16 12:00:00+00	2025-01-15 12:00:00+00
18016	5016	692	BRONZE	2024-12-14 12:00:00+00	2025-01-15 12:00:00+00
18017	5017	729	BRONZE	2024-12-12 12:00:00+00	2025-01-15 12:00:00+00
18018	5018	766	BRONZE	2024-12-10 12:00:00+00	2025-01-15 12:00:00+00
18019	5019	803	BRONZE	2024-12-08 12:00:00+00	2025-01-15 12:00:00+00
18020	5020	840	BRONZE	2024-12-06 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: loyalty_transactions; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.loyalty_transactions (loyalty_transaction_id, loyalty_account_id, customer_id, transaction_type, points_delta, balance_after, external_reference, description, created_at) FROM stdin;
19001	18001	5001	CREDIT	137	137	SEED-LOYALTY-001	Initial generated loyalty credit	2025-01-14 12:00:00+00
19002	18002	5002	CREDIT	174	174	SEED-LOYALTY-002	Initial generated loyalty credit	2025-01-13 12:00:00+00
19003	18003	5003	CREDIT	211	211	SEED-LOYALTY-003	Initial generated loyalty credit	2025-01-12 12:00:00+00
19004	18004	5004	CREDIT	248	248	SEED-LOYALTY-004	Initial generated loyalty credit	2025-01-11 12:00:00+00
19005	18005	5005	CREDIT	285	285	SEED-LOYALTY-005	Initial generated loyalty credit	2025-01-10 12:00:00+00
19006	18006	5006	CREDIT	322	322	SEED-LOYALTY-006	Initial generated loyalty credit	2025-01-09 12:00:00+00
19007	18007	5007	CREDIT	359	359	SEED-LOYALTY-007	Initial generated loyalty credit	2025-01-08 12:00:00+00
19008	18008	5008	CREDIT	396	396	SEED-LOYALTY-008	Initial generated loyalty credit	2025-01-07 12:00:00+00
19009	18009	5009	CREDIT	433	433	SEED-LOYALTY-009	Initial generated loyalty credit	2025-01-06 12:00:00+00
19010	18010	5010	CREDIT	470	470	SEED-LOYALTY-010	Initial generated loyalty credit	2025-01-05 12:00:00+00
19011	18011	5011	CREDIT	507	507	SEED-LOYALTY-011	Initial generated loyalty credit	2025-01-04 12:00:00+00
19012	18012	5012	CREDIT	544	544	SEED-LOYALTY-012	Initial generated loyalty credit	2025-01-03 12:00:00+00
19013	18013	5013	CREDIT	581	581	SEED-LOYALTY-013	Initial generated loyalty credit	2025-01-02 12:00:00+00
19014	18014	5014	CREDIT	618	618	SEED-LOYALTY-014	Initial generated loyalty credit	2025-01-01 12:00:00+00
19015	18015	5015	CREDIT	655	655	SEED-LOYALTY-015	Initial generated loyalty credit	2024-12-31 12:00:00+00
19016	18016	5016	CREDIT	692	692	SEED-LOYALTY-016	Initial generated loyalty credit	2024-12-30 12:00:00+00
19017	18017	5017	CREDIT	729	729	SEED-LOYALTY-017	Initial generated loyalty credit	2024-12-29 12:00:00+00
19018	18018	5018	CREDIT	766	766	SEED-LOYALTY-018	Initial generated loyalty credit	2024-12-28 12:00:00+00
19019	18019	5019	CREDIT	803	803	SEED-LOYALTY-019	Initial generated loyalty credit	2024-12-27 12:00:00+00
19020	18020	5020	CREDIT	840	840	SEED-LOYALTY-020	Initial generated loyalty credit	2024-12-26 12:00:00+00
\.


--
-- Data for Name: order_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.order_items (order_item_id, order_id, product_id, quantity, unit_price) FROM stdin;
26001	25001	7001	2.00	67.25
26002	25002	7002	3.00	84.50
26003	25003	7003	4.00	101.75
26004	25004	7004	1.00	119.00
26005	25005	7005	2.00	136.25
26006	25006	7006	3.00	153.50
26007	25007	7007	4.00	170.75
26008	25008	7008	1.00	188.00
26009	25009	7009	2.00	205.25
26010	25010	7010	3.00	222.50
26011	25011	7011	4.00	239.75
26012	25012	7012	1.00	257.00
26013	25013	7013	2.00	274.25
26014	25014	7014	3.00	291.50
26015	25015	7015	4.00	308.75
26016	25016	7016	1.00	326.00
26017	25017	7017	2.00	343.25
26018	25018	7018	3.00	360.50
26019	25019	7019	4.00	377.75
26020	25020	7020	1.00	395.00
\.


--
-- Data for Name: order_status_history; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.order_status_history (history_id, order_id, previous_status, new_status, changed_at, changed_by, notes) FROM stdin;
27001	25001	SHIPPED	DELIVERED	2025-01-14 12:00:00+00	seed-loader	Generated delivery completion
27002	25002	SHIPPED	DELIVERED	2025-01-13 12:00:00+00	seed-loader	Generated delivery completion
27003	25003	SHIPPED	DELIVERED	2025-01-12 12:00:00+00	seed-loader	Generated delivery completion
27004	25004	SHIPPED	DELIVERED	2025-01-11 12:00:00+00	seed-loader	Generated delivery completion
27005	25005	SHIPPED	DELIVERED	2025-01-10 12:00:00+00	seed-loader	Generated delivery completion
27006	25006	SHIPPED	DELIVERED	2025-01-09 12:00:00+00	seed-loader	Generated delivery completion
27007	25007	SHIPPED	DELIVERED	2025-01-08 12:00:00+00	seed-loader	Generated delivery completion
27008	25008	SHIPPED	DELIVERED	2025-01-07 12:00:00+00	seed-loader	Generated delivery completion
27009	25009	SHIPPED	DELIVERED	2025-01-06 12:00:00+00	seed-loader	Generated delivery completion
27010	25010	SHIPPED	DELIVERED	2025-01-05 12:00:00+00	seed-loader	Generated delivery completion
27011	25011	SHIPPED	DELIVERED	2025-01-04 12:00:00+00	seed-loader	Generated delivery completion
27012	25012	SHIPPED	DELIVERED	2025-01-03 12:00:00+00	seed-loader	Generated delivery completion
27013	25013	SHIPPED	DELIVERED	2025-01-02 12:00:00+00	seed-loader	Generated delivery completion
27014	25014	SHIPPED	DELIVERED	2025-01-01 12:00:00+00	seed-loader	Generated delivery completion
27015	25015	SHIPPED	DELIVERED	2024-12-31 12:00:00+00	seed-loader	Generated delivery completion
27016	25016	SHIPPED	DELIVERED	2024-12-30 12:00:00+00	seed-loader	Generated delivery completion
27017	25017	SHIPPED	DELIVERED	2024-12-29 12:00:00+00	seed-loader	Generated delivery completion
27018	25018	SHIPPED	DELIVERED	2024-12-28 12:00:00+00	seed-loader	Generated delivery completion
27019	25019	SHIPPED	DELIVERED	2024-12-27 12:00:00+00	seed-loader	Generated delivery completion
27020	25020	SHIPPED	DELIVERED	2024-12-26 12:00:00+00	seed-loader	Generated delivery completion
\.


--
-- Data for Name: orders; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.orders (order_id, customer_id, order_date, status, total_amount, created_at, updated_at) FROM stdin;
25001	5001	2024-12-15 12:00:00	DELIVERED	134.50	2024-12-14 12:00:00	2025-01-14 12:00:00
25002	5002	2024-12-14 12:00:00	DELIVERED	253.50	2024-12-13 12:00:00	2025-01-13 12:00:00
25003	5003	2024-12-13 12:00:00	DELIVERED	407.00	2024-12-12 12:00:00	2025-01-12 12:00:00
25004	5004	2024-12-12 12:00:00	DELIVERED	119.00	2024-12-11 12:00:00	2025-01-11 12:00:00
25005	5005	2024-12-11 12:00:00	DELIVERED	272.50	2024-12-10 12:00:00	2025-01-10 12:00:00
25006	5006	2024-12-10 12:00:00	DELIVERED	460.50	2024-12-09 12:00:00	2025-01-09 12:00:00
25007	5007	2024-12-09 12:00:00	DELIVERED	683.00	2024-12-08 12:00:00	2025-01-08 12:00:00
25008	5008	2024-12-08 12:00:00	DELIVERED	188.00	2024-12-07 12:00:00	2025-01-07 12:00:00
25009	5009	2024-12-07 12:00:00	DELIVERED	410.50	2024-12-06 12:00:00	2025-01-06 12:00:00
25010	5010	2024-12-06 12:00:00	DELIVERED	667.50	2024-12-05 12:00:00	2025-01-05 12:00:00
25011	5011	2024-12-05 12:00:00	DELIVERED	959.00	2024-12-04 12:00:00	2025-01-04 12:00:00
25012	5012	2024-12-04 12:00:00	DELIVERED	257.00	2024-12-03 12:00:00	2025-01-03 12:00:00
25013	5013	2024-12-03 12:00:00	DELIVERED	548.50	2024-12-02 12:00:00	2025-01-02 12:00:00
25014	5014	2024-12-02 12:00:00	DELIVERED	874.50	2024-12-01 12:00:00	2025-01-01 12:00:00
25015	5015	2024-12-01 12:00:00	DELIVERED	1235.00	2024-11-30 12:00:00	2024-12-31 12:00:00
25016	5016	2024-11-30 12:00:00	DELIVERED	326.00	2024-11-29 12:00:00	2024-12-30 12:00:00
25017	5017	2024-11-29 12:00:00	DELIVERED	686.50	2024-11-28 12:00:00	2024-12-29 12:00:00
25018	5018	2024-11-28 12:00:00	DELIVERED	1081.50	2024-11-27 12:00:00	2024-12-28 12:00:00
25019	5019	2024-11-27 12:00:00	DELIVERED	1511.00	2024-11-26 12:00:00	2024-12-27 12:00:00
25020	5020	2024-11-26 12:00:00	DELIVERED	395.00	2024-11-25 12:00:00	2024-12-26 12:00:00
\.


--
-- Data for Name: payment_attempts; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.payment_attempts (payment_attempt_id, payment_id, attempt_number, idempotency_key, attempt_status, processor_transaction_id, failure_reason, attempted_at) FROM stdin;
29001	28001	1	PAY-ATTEMPT-0001	SUCCEEDED	ATTEMPT-TXN-0001	\N	2024-12-14 12:00:00+00
29002	28002	1	PAY-ATTEMPT-0002	SUCCEEDED	ATTEMPT-TXN-0002	\N	2024-12-13 12:00:00+00
29003	28003	1	PAY-ATTEMPT-0003	SUCCEEDED	ATTEMPT-TXN-0003	\N	2024-12-12 12:00:00+00
29004	28004	1	PAY-ATTEMPT-0004	SUCCEEDED	ATTEMPT-TXN-0004	\N	2024-12-11 12:00:00+00
29005	28005	1	PAY-ATTEMPT-0005	SUCCEEDED	ATTEMPT-TXN-0005	\N	2024-12-10 12:00:00+00
29006	28006	1	PAY-ATTEMPT-0006	SUCCEEDED	ATTEMPT-TXN-0006	\N	2024-12-09 12:00:00+00
29007	28007	1	PAY-ATTEMPT-0007	SUCCEEDED	ATTEMPT-TXN-0007	\N	2024-12-08 12:00:00+00
29008	28008	1	PAY-ATTEMPT-0008	SUCCEEDED	ATTEMPT-TXN-0008	\N	2024-12-07 12:00:00+00
29009	28009	1	PAY-ATTEMPT-0009	SUCCEEDED	ATTEMPT-TXN-0009	\N	2024-12-06 12:00:00+00
29010	28010	1	PAY-ATTEMPT-0010	SUCCEEDED	ATTEMPT-TXN-0010	\N	2024-12-05 12:00:00+00
29011	28011	1	PAY-ATTEMPT-0011	SUCCEEDED	ATTEMPT-TXN-0011	\N	2024-12-04 12:00:00+00
29012	28012	1	PAY-ATTEMPT-0012	SUCCEEDED	ATTEMPT-TXN-0012	\N	2024-12-03 12:00:00+00
29013	28013	1	PAY-ATTEMPT-0013	SUCCEEDED	ATTEMPT-TXN-0013	\N	2024-12-02 12:00:00+00
29014	28014	1	PAY-ATTEMPT-0014	SUCCEEDED	ATTEMPT-TXN-0014	\N	2024-12-01 12:00:00+00
29015	28015	1	PAY-ATTEMPT-0015	SUCCEEDED	ATTEMPT-TXN-0015	\N	2024-11-30 12:00:00+00
29016	28016	1	PAY-ATTEMPT-0016	SUCCEEDED	ATTEMPT-TXN-0016	\N	2024-11-29 12:00:00+00
29017	28017	1	PAY-ATTEMPT-0017	SUCCEEDED	ATTEMPT-TXN-0017	\N	2024-11-28 12:00:00+00
29018	28018	1	PAY-ATTEMPT-0018	SUCCEEDED	ATTEMPT-TXN-0018	\N	2024-11-27 12:00:00+00
29019	28019	1	PAY-ATTEMPT-0019	SUCCEEDED	ATTEMPT-TXN-0019	\N	2024-11-26 12:00:00+00
29020	28020	1	PAY-ATTEMPT-0020	SUCCEEDED	ATTEMPT-TXN-0020	\N	2024-11-25 12:00:00+00
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.payments (payment_id, order_id, customer_id, payment_method, amount, paid_at, confirmation, created_at, processor_transaction_id, payment_status, failure_reason) FROM stdin;
28001	25001	5001	DIGITAL_WALLET	134.50	2024-12-15 12:00:00	CONF-0001	2024-12-14 12:00:00	TXN-000001-000001	PARTIALLY_REFUNDED	\N
28002	25002	5002	BANK_TRANSFER	253.50	2024-12-14 12:00:00	CONF-0002	2024-12-13 12:00:00	TXN-000002-000002	PARTIALLY_REFUNDED	\N
28003	25003	5003	GIFT_CARD	407.00	2024-12-13 12:00:00	CONF-0003	2024-12-12 12:00:00	TXN-000003-000003	PARTIALLY_REFUNDED	\N
28004	25004	5004	CASH_ON_DELIVERY	119.00	2024-12-12 12:00:00	CONF-0004	2024-12-11 12:00:00	TXN-000004-000004	PARTIALLY_REFUNDED	\N
28005	25005	5005	CARD	272.50	2024-12-11 12:00:00	CONF-0005	2024-12-10 12:00:00	TXN-000005-000005	PARTIALLY_REFUNDED	\N
28006	25006	5006	DIGITAL_WALLET	460.50	2024-12-10 12:00:00	CONF-0006	2024-12-09 12:00:00	TXN-000006-000006	PARTIALLY_REFUNDED	\N
28007	25007	5007	BANK_TRANSFER	683.00	2024-12-09 12:00:00	CONF-0007	2024-12-08 12:00:00	TXN-000007-000007	PARTIALLY_REFUNDED	\N
28008	25008	5008	GIFT_CARD	188.00	2024-12-08 12:00:00	CONF-0008	2024-12-07 12:00:00	TXN-000008-000008	PARTIALLY_REFUNDED	\N
28009	25009	5009	CASH_ON_DELIVERY	410.50	2024-12-07 12:00:00	CONF-0009	2024-12-06 12:00:00	TXN-000009-000009	PARTIALLY_REFUNDED	\N
28010	25010	5010	CARD	667.50	2024-12-06 12:00:00	CONF-0010	2024-12-05 12:00:00	TXN-000010-000010	PARTIALLY_REFUNDED	\N
28011	25011	5011	DIGITAL_WALLET	959.00	2024-12-05 12:00:00	CONF-0011	2024-12-04 12:00:00	TXN-000011-000011	PARTIALLY_REFUNDED	\N
28012	25012	5012	BANK_TRANSFER	257.00	2024-12-04 12:00:00	CONF-0012	2024-12-03 12:00:00	TXN-000012-000012	PARTIALLY_REFUNDED	\N
28013	25013	5013	GIFT_CARD	548.50	2024-12-03 12:00:00	CONF-0013	2024-12-02 12:00:00	TXN-000013-000013	PARTIALLY_REFUNDED	\N
28014	25014	5014	CASH_ON_DELIVERY	874.50	2024-12-02 12:00:00	CONF-0014	2024-12-01 12:00:00	TXN-000014-000014	PARTIALLY_REFUNDED	\N
28015	25015	5015	CARD	1235.00	2024-12-01 12:00:00	CONF-0015	2024-11-30 12:00:00	TXN-000015-000015	PARTIALLY_REFUNDED	\N
28016	25016	5016	DIGITAL_WALLET	326.00	2024-11-30 12:00:00	CONF-0016	2024-11-29 12:00:00	TXN-000016-000016	PARTIALLY_REFUNDED	\N
28017	25017	5017	BANK_TRANSFER	686.50	2024-11-29 12:00:00	CONF-0017	2024-11-28 12:00:00	TXN-000017-000017	PARTIALLY_REFUNDED	\N
28018	25018	5018	GIFT_CARD	1081.50	2024-11-28 12:00:00	CONF-0018	2024-11-27 12:00:00	TXN-000018-000018	PARTIALLY_REFUNDED	\N
28019	25019	5019	CASH_ON_DELIVERY	1511.00	2024-11-27 12:00:00	CONF-0019	2024-11-26 12:00:00	TXN-000019-000019	PARTIALLY_REFUNDED	\N
28020	25020	5020	CARD	395.00	2024-11-26 12:00:00	CONF-0020	2024-11-25 12:00:00	TXN-000020-000020	PARTIALLY_REFUNDED	\N
\.


--
-- Data for Name: price_list_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.price_list_items (price_list_item_id, price_list_id, product_id, price, minimum_quantity, valid_from, valid_to, created_at, updated_at) FROM stdin;
21001	20001	7001	63.89	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
21002	20002	7002	80.28	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
21003	20003	7003	96.66	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
21004	20004	7004	113.05	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
21005	20005	7005	129.44	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
21006	20006	7006	145.83	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
21007	20007	7007	162.21	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
21008	20008	7008	178.60	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
21009	20009	7009	194.99	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
21010	20010	7010	211.38	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
21011	20011	7011	227.76	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
21012	20012	7012	244.15	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
21013	20013	7013	260.54	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
21014	20014	7014	276.93	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
21015	20015	7015	293.31	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
21016	20016	7016	309.70	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
21017	20017	7017	326.09	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
21018	20018	7018	342.48	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
21019	20019	7019	358.86	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
21020	20020	7020	375.25	1.00	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: price_lists; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.price_lists (price_list_id, name, currency_code, valid_from, valid_to, is_active, priority, created_at, updated_at) FROM stdin;
20001	Price List 01 Name01	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	1	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
20002	Price List 02 Name02	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	2	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
20003	Price List 03 Name03	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	3	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
20004	Price List 04 Name04	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	4	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
20005	Price List 05 Name05	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	5	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
20006	Price List 06 Name06	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	6	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
20007	Price List 07 Name07	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	7	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
20008	Price List 08 Name08	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	8	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
20009	Price List 09 Name09	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	9	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
20010	Price List 10 Name10	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	10	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
20011	Price List 11 Name11	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	11	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
20012	Price List 12 Name12	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	12	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
20013	Price List 13 Name13	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	13	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
20014	Price List 14 Name14	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	14	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
20015	Price List 15 Name15	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	15	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
20016	Price List 16 Name16	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	16	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
20017	Price List 17 Name17	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	17	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
20018	Price List 18 Name18	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	18	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
20019	Price List 19 Name19	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	19	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
20020	Price List 20 Name20	USD	2024-12-16 12:00:00+00	2026-01-15 12:00:00+00	Y	20	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: product_attribute_values; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.product_attribute_values (value_id, product_id, attribute_id, attribute_value) FROM stdin;
10001	7001	9001	Value Name01
10002	7002	9002	20
10003	7003	9003	false
10004	7004	9004	2025-01-19
10005	7005	9005	Value Name05
10006	7006	9006	60
10007	7007	9007	false
10008	7008	9008	2025-01-23
10009	7009	9009	Value Name09
10010	7010	9010	100
10011	7011	9011	false
10012	7012	9012	2025-01-27
10013	7013	9013	Value Name13
10014	7014	9014	140
10015	7015	9015	false
10016	7016	9016	2025-01-31
10017	7017	9017	Value Name17
10018	7018	9018	180
10019	7019	9019	false
10020	7020	9020	2025-02-04
\.


--
-- Data for Name: product_attributes; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.product_attributes (attribute_id, attribute_name, data_type, is_required) FROM stdin;
9001	Attribute 01 Name01	TEXT	N
9002	Attribute 02 Name02	NUMBER	N
9003	Attribute 03 Name03	BOOLEAN	Y
9004	Attribute 04 Name04	DATE	N
9005	Attribute 05 Name05	TEXT	N
9006	Attribute 06 Name06	NUMBER	Y
9007	Attribute 07 Name07	BOOLEAN	N
9008	Attribute 08 Name08	DATE	N
9009	Attribute 09 Name09	TEXT	Y
9010	Attribute 10 Name10	NUMBER	N
9011	Attribute 11 Name11	BOOLEAN	N
9012	Attribute 12 Name12	DATE	Y
9013	Attribute 13 Name13	TEXT	N
9014	Attribute 14 Name14	NUMBER	N
9015	Attribute 15 Name15	BOOLEAN	Y
9016	Attribute 16 Name16	DATE	N
9017	Attribute 17 Name17	TEXT	N
9018	Attribute 18 Name18	NUMBER	Y
9019	Attribute 19 Name19	BOOLEAN	N
9020	Attribute 20 Name20	DATE	N
\.


--
-- Data for Name: product_bundle_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.product_bundle_items (bundle_item_id, bundle_id, product_id, quantity) FROM stdin;
12001	11001	7001	1
12002	11002	7002	1
12003	11003	7003	1
12004	11004	7004	1
12005	11005	7005	1
12006	11006	7006	1
12007	11007	7007	1
12008	11008	7008	1
12009	11009	7009	1
12010	11010	7010	1
12011	11011	7011	1
12012	11012	7012	1
12013	11013	7013	1
12014	11014	7014	1
12015	11015	7015	1
12016	11016	7016	1
12017	11017	7017	1
12018	11018	7018	1
12019	11019	7019	1
12020	11020	7020	1
\.


--
-- Data for Name: product_bundles; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.product_bundles (bundle_id, bundle_name, description, price, is_active, created_at, updated_at) FROM stdin;
11001	Bundle 01 Name01	Generated bundle containing product row 1	60.53	Y	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
11002	Bundle 02 Name02	Generated bundle containing product row 2	76.05	Y	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
11003	Bundle 03 Name03	Generated bundle containing product row 3	91.58	Y	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
11004	Bundle 04 Name04	Generated bundle containing product row 4	107.10	Y	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
11005	Bundle 05 Name05	Generated bundle containing product row 5	122.63	Y	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
11006	Bundle 06 Name06	Generated bundle containing product row 6	138.15	Y	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
11007	Bundle 07 Name07	Generated bundle containing product row 7	153.68	Y	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
11008	Bundle 08 Name08	Generated bundle containing product row 8	169.20	Y	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
11009	Bundle 09 Name09	Generated bundle containing product row 9	184.73	Y	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
11010	Bundle 10 Name10	Generated bundle containing product row 10	200.25	Y	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
11011	Bundle 11 Name11	Generated bundle containing product row 11	215.78	Y	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
11012	Bundle 12 Name12	Generated bundle containing product row 12	231.30	Y	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
11013	Bundle 13 Name13	Generated bundle containing product row 13	246.83	Y	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
11014	Bundle 14 Name14	Generated bundle containing product row 14	262.35	Y	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
11015	Bundle 15 Name15	Generated bundle containing product row 15	277.88	Y	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
11016	Bundle 16 Name16	Generated bundle containing product row 16	293.40	Y	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
11017	Bundle 17 Name17	Generated bundle containing product row 17	308.93	Y	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
11018	Bundle 18 Name18	Generated bundle containing product row 18	324.45	Y	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
11019	Bundle 19 Name19	Generated bundle containing product row 19	339.98	Y	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
11020	Bundle 20 Name20	Generated bundle containing product row 20	355.50	Y	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: product_images; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.product_images (image_id, product_id, image_url, alt_text, sort_order, is_primary) FROM stdin;
13001	7001	https://images.example.test/products/7001.jpg	Generated image for product 1	0	Y
13002	7002	https://images.example.test/products/7002.jpg	Generated image for product 2	0	Y
13003	7003	https://images.example.test/products/7003.jpg	Generated image for product 3	0	Y
13004	7004	https://images.example.test/products/7004.jpg	Generated image for product 4	0	Y
13005	7005	https://images.example.test/products/7005.jpg	Generated image for product 5	0	Y
13006	7006	https://images.example.test/products/7006.jpg	Generated image for product 6	0	Y
13007	7007	https://images.example.test/products/7007.jpg	Generated image for product 7	0	Y
13008	7008	https://images.example.test/products/7008.jpg	Generated image for product 8	0	Y
13009	7009	https://images.example.test/products/7009.jpg	Generated image for product 9	0	Y
13010	7010	https://images.example.test/products/7010.jpg	Generated image for product 10	0	Y
13011	7011	https://images.example.test/products/7011.jpg	Generated image for product 11	0	Y
13012	7012	https://images.example.test/products/7012.jpg	Generated image for product 12	0	Y
13013	7013	https://images.example.test/products/7013.jpg	Generated image for product 13	0	Y
13014	7014	https://images.example.test/products/7014.jpg	Generated image for product 14	0	Y
13015	7015	https://images.example.test/products/7015.jpg	Generated image for product 15	0	Y
13016	7016	https://images.example.test/products/7016.jpg	Generated image for product 16	0	Y
13017	7017	https://images.example.test/products/7017.jpg	Generated image for product 17	0	Y
13018	7018	https://images.example.test/products/7018.jpg	Generated image for product 18	0	Y
13019	7019	https://images.example.test/products/7019.jpg	Generated image for product 19	0	Y
13020	7020	https://images.example.test/products/7020.jpg	Generated image for product 20	0	Y
\.


--
-- Data for Name: products; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.products (product_id, sku, name, description, price, is_active, created_at, updated_at, category_id) FROM stdin;
7001	SKU-001-000001	Product 01 Name01	Generated product description for demonstration row 1	67.25	Y	2025-01-13 12:00:00	2025-01-15 11:00:00	6001
7002	SKU-002-000002	Product 02 Name02	Generated product description for demonstration row 2	84.50	Y	2025-01-11 12:00:00	2025-01-15 10:00:00	6002
7003	SKU-003-000003	Product 03 Name03	Generated product description for demonstration row 3	101.75	Y	2025-01-09 12:00:00	2025-01-15 09:00:00	6003
7004	SKU-004-000004	Product 04 Name04	Generated product description for demonstration row 4	119.00	Y	2025-01-07 12:00:00	2025-01-15 08:00:00	6004
7005	SKU-005-000005	Product 05 Name05	Generated product description for demonstration row 5	136.25	Y	2025-01-05 12:00:00	2025-01-15 07:00:00	6005
7006	SKU-006-000006	Product 06 Name06	Generated product description for demonstration row 6	153.50	Y	2025-01-03 12:00:00	2025-01-15 06:00:00	6006
7007	SKU-007-000007	Product 07 Name07	Generated product description for demonstration row 7	170.75	Y	2025-01-01 12:00:00	2025-01-15 05:00:00	6007
7008	SKU-008-000008	Product 08 Name08	Generated product description for demonstration row 8	188.00	Y	2024-12-30 12:00:00	2025-01-15 04:00:00	6008
7009	SKU-009-000009	Product 09 Name09	Generated product description for demonstration row 9	205.25	Y	2024-12-28 12:00:00	2025-01-15 03:00:00	6009
7010	SKU-010-000010	Product 10 Name10	Generated product description for demonstration row 10	222.50	Y	2024-12-26 12:00:00	2025-01-15 02:00:00	6010
7011	SKU-011-000011	Product 11 Name11	Generated product description for demonstration row 11	239.75	Y	2024-12-24 12:00:00	2025-01-15 01:00:00	6011
7012	SKU-012-000012	Product 12 Name12	Generated product description for demonstration row 12	257.00	Y	2024-12-22 12:00:00	2025-01-15 00:00:00	6012
7013	SKU-013-000013	Product 13 Name13	Generated product description for demonstration row 13	274.25	Y	2024-12-20 12:00:00	2025-01-14 23:00:00	6013
7014	SKU-014-000014	Product 14 Name14	Generated product description for demonstration row 14	291.50	Y	2024-12-18 12:00:00	2025-01-14 22:00:00	6014
7015	SKU-015-000015	Product 15 Name15	Generated product description for demonstration row 15	308.75	Y	2024-12-16 12:00:00	2025-01-14 21:00:00	6015
7016	SKU-016-000016	Product 16 Name16	Generated product description for demonstration row 16	326.00	Y	2024-12-14 12:00:00	2025-01-14 20:00:00	6016
7017	SKU-017-000017	Product 17 Name17	Generated product description for demonstration row 17	343.25	Y	2024-12-12 12:00:00	2025-01-14 19:00:00	6017
7018	SKU-018-000018	Product 18 Name18	Generated product description for demonstration row 18	360.50	Y	2024-12-10 12:00:00	2025-01-14 18:00:00	6018
7019	SKU-019-000019	Product 19 Name19	Generated product description for demonstration row 19	377.75	Y	2024-12-08 12:00:00	2025-01-14 17:00:00	6019
7020	SKU-020-000020	Product 20 Name20	Generated product description for demonstration row 20	395.00	Y	2024-12-06 12:00:00	2025-01-14 16:00:00	6020
\.


--
-- Data for Name: promotion_rules; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.promotion_rules (promotion_rule_id, promotion_id, rule_type, rule_operator, rule_value, created_at) FROM stdin;
23001	22001	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	21	2025-01-14 12:00:00+00
23002	22002	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	22	2025-01-13 12:00:00+00
23003	22003	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	23	2025-01-12 12:00:00+00
23004	22004	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	24	2025-01-11 12:00:00+00
23005	22005	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	25	2025-01-10 12:00:00+00
23006	22006	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	26	2025-01-09 12:00:00+00
23007	22007	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	27	2025-01-08 12:00:00+00
23008	22008	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	28	2025-01-07 12:00:00+00
23009	22009	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	29	2025-01-06 12:00:00+00
23010	22010	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	30	2025-01-05 12:00:00+00
23011	22011	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	31	2025-01-04 12:00:00+00
23012	22012	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	32	2025-01-03 12:00:00+00
23013	22013	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	33	2025-01-02 12:00:00+00
23014	22014	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	34	2025-01-01 12:00:00+00
23015	22015	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	35	2024-12-31 12:00:00+00
23016	22016	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	36	2024-12-30 12:00:00+00
23017	22017	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	37	2024-12-29 12:00:00+00
23018	22018	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	38	2024-12-28 12:00:00+00
23019	22019	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	39	2024-12-27 12:00:00+00
23020	22020	MINIMUM_SUBTOTAL	GREATER_THAN_OR_EQUAL	40	2024-12-26 12:00:00+00
\.


--
-- Data for Name: promotions; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.promotions (promotion_id, name, description, discount_type, discount_value, valid_from, valid_to, is_active, priority, usage_limit, usage_count, created_at, updated_at) FROM stdin;
22001	Promotion 01 Name01	Generated promotion for demonstration row 1	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	1	1000	1	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
22002	Promotion 02 Name02	Generated promotion for demonstration row 2	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	2	1000	2	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
22003	Promotion 03 Name03	Generated promotion for demonstration row 3	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	3	1000	3	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
22004	Promotion 04 Name04	Generated promotion for demonstration row 4	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	4	1000	4	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
22005	Promotion 05 Name05	Generated promotion for demonstration row 5	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	5	1000	5	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
22006	Promotion 06 Name06	Generated promotion for demonstration row 6	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	6	1000	6	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
22007	Promotion 07 Name07	Generated promotion for demonstration row 7	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	7	1000	7	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
22008	Promotion 08 Name08	Generated promotion for demonstration row 8	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	8	1000	8	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
22009	Promotion 09 Name09	Generated promotion for demonstration row 9	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	9	1000	9	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
22010	Promotion 10 Name10	Generated promotion for demonstration row 10	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	10	1000	10	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
22011	Promotion 11 Name11	Generated promotion for demonstration row 11	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	11	1000	11	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
22012	Promotion 12 Name12	Generated promotion for demonstration row 12	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	12	1000	12	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
22013	Promotion 13 Name13	Generated promotion for demonstration row 13	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	13	1000	13	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
22014	Promotion 14 Name14	Generated promotion for demonstration row 14	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	14	1000	14	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
22015	Promotion 15 Name15	Generated promotion for demonstration row 15	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	15	1000	15	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
22016	Promotion 16 Name16	Generated promotion for demonstration row 16	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	16	1000	16	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
22017	Promotion 17 Name17	Generated promotion for demonstration row 17	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	17	1000	17	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
22018	Promotion 18 Name18	Generated promotion for demonstration row 18	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	18	1000	18	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
22019	Promotion 19 Name19	Generated promotion for demonstration row 19	FIXED_AMOUNT	5.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	19	1000	19	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
22020	Promotion 20 Name20	Generated promotion for demonstration row 20	PERCENTAGE	10.00	2025-01-05 12:00:00+00	2025-04-15 12:00:00+00	Y	20	1000	20	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: purchase_order_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.purchase_order_items (purchase_order_item_id, purchase_order_id, supplier_product_id, product_id, ordered_quantity, received_quantity, unit_cost, line_total) FROM stdin;
41001	40001	39001	7001	10	5	33.63	336.30
41002	40002	39002	7002	10	5	42.25	422.50
41003	40003	39003	7003	10	5	50.88	508.80
41004	40004	39004	7004	10	5	59.50	595.00
41005	40005	39005	7005	10	5	68.13	681.30
41006	40006	39006	7006	10	5	76.75	767.50
41007	40007	39007	7007	10	5	85.38	853.80
41008	40008	39008	7008	10	5	94.00	940.00
41009	40009	39009	7009	10	5	102.63	1026.30
41010	40010	39010	7010	10	5	111.25	1112.50
41011	40011	39011	7011	10	5	119.88	1198.80
41012	40012	39012	7012	10	5	128.50	1285.00
41013	40013	39013	7013	10	5	137.13	1371.30
41014	40014	39014	7014	10	5	145.75	1457.50
41015	40015	39015	7015	10	5	154.38	1543.80
41016	40016	39016	7016	10	5	163.00	1630.00
41017	40017	39017	7017	10	5	171.63	1716.30
41018	40018	39018	7018	10	5	180.25	1802.50
41019	40019	39019	7019	10	5	188.88	1888.80
41020	40020	39020	7020	10	5	197.50	1975.00
\.


--
-- Data for Name: purchase_orders; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.purchase_orders (purchase_order_id, po_number, supplier_id, warehouse_id, purchase_order_status, order_date, expected_date, subtotal, tax_amount, shipping_amount, total_amount, created_by, approved_by, approved_at, created_at, updated_at) FROM stdin;
40001	PO-SEED-0001	38001	34001	PARTIALLY_RECEIVED	2024-12-25	2025-01-16	336.30	26.90	15.00	378.20	buyer-01	approver-01	2024-12-30 12:00:00+00	2024-12-25 12:00:00+00	2025-01-14 12:00:00+00
40002	PO-SEED-0002	38002	34002	PARTIALLY_RECEIVED	2024-12-24	2025-01-17	422.50	33.80	15.00	471.30	buyer-02	approver-02	2024-12-29 12:00:00+00	2024-12-24 12:00:00+00	2025-01-13 12:00:00+00
40003	PO-SEED-0003	38003	34003	PARTIALLY_RECEIVED	2024-12-23	2025-01-18	508.80	40.70	15.00	564.50	buyer-03	approver-03	2024-12-28 12:00:00+00	2024-12-23 12:00:00+00	2025-01-12 12:00:00+00
40004	PO-SEED-0004	38004	34004	PARTIALLY_RECEIVED	2024-12-22	2025-01-19	595.00	47.60	15.00	657.60	buyer-04	approver-04	2024-12-27 12:00:00+00	2024-12-22 12:00:00+00	2025-01-11 12:00:00+00
40005	PO-SEED-0005	38005	34005	PARTIALLY_RECEIVED	2024-12-21	2025-01-20	681.30	54.50	15.00	750.80	buyer-05	approver-05	2024-12-26 12:00:00+00	2024-12-21 12:00:00+00	2025-01-10 12:00:00+00
40006	PO-SEED-0006	38006	34006	PARTIALLY_RECEIVED	2024-12-20	2025-01-21	767.50	61.40	15.00	843.90	buyer-06	approver-06	2024-12-25 12:00:00+00	2024-12-20 12:00:00+00	2025-01-09 12:00:00+00
40007	PO-SEED-0007	38007	34007	PARTIALLY_RECEIVED	2024-12-19	2025-01-22	853.80	68.30	15.00	937.10	buyer-07	approver-07	2024-12-24 12:00:00+00	2024-12-19 12:00:00+00	2025-01-08 12:00:00+00
40008	PO-SEED-0008	38008	34008	PARTIALLY_RECEIVED	2024-12-18	2025-01-23	940.00	75.20	15.00	1030.20	buyer-08	approver-08	2024-12-23 12:00:00+00	2024-12-18 12:00:00+00	2025-01-07 12:00:00+00
40009	PO-SEED-0009	38009	34009	PARTIALLY_RECEIVED	2024-12-17	2025-01-24	1026.30	82.10	15.00	1123.40	buyer-09	approver-09	2024-12-22 12:00:00+00	2024-12-17 12:00:00+00	2025-01-06 12:00:00+00
40010	PO-SEED-0010	38010	34010	PARTIALLY_RECEIVED	2024-12-16	2025-01-25	1112.50	89.00	15.00	1216.50	buyer-10	approver-10	2024-12-21 12:00:00+00	2024-12-16 12:00:00+00	2025-01-05 12:00:00+00
40011	PO-SEED-0011	38011	34011	PARTIALLY_RECEIVED	2024-12-15	2025-01-26	1198.80	95.90	15.00	1309.70	buyer-11	approver-11	2024-12-20 12:00:00+00	2024-12-15 12:00:00+00	2025-01-04 12:00:00+00
40012	PO-SEED-0012	38012	34012	PARTIALLY_RECEIVED	2024-12-14	2025-01-27	1285.00	102.80	15.00	1402.80	buyer-12	approver-12	2024-12-19 12:00:00+00	2024-12-14 12:00:00+00	2025-01-03 12:00:00+00
40013	PO-SEED-0013	38013	34013	PARTIALLY_RECEIVED	2024-12-13	2025-01-28	1371.30	109.70	15.00	1496.00	buyer-13	approver-13	2024-12-18 12:00:00+00	2024-12-13 12:00:00+00	2025-01-02 12:00:00+00
40014	PO-SEED-0014	38014	34014	PARTIALLY_RECEIVED	2024-12-12	2025-01-29	1457.50	116.60	15.00	1589.10	buyer-14	approver-14	2024-12-17 12:00:00+00	2024-12-12 12:00:00+00	2025-01-01 12:00:00+00
40015	PO-SEED-0015	38015	34015	PARTIALLY_RECEIVED	2024-12-11	2025-01-30	1543.80	123.50	15.00	1682.30	buyer-15	approver-15	2024-12-16 12:00:00+00	2024-12-11 12:00:00+00	2024-12-31 12:00:00+00
40016	PO-SEED-0016	38016	34016	PARTIALLY_RECEIVED	2024-12-10	2025-01-31	1630.00	130.40	15.00	1775.40	buyer-16	approver-16	2024-12-15 12:00:00+00	2024-12-10 12:00:00+00	2024-12-30 12:00:00+00
40017	PO-SEED-0017	38017	34017	PARTIALLY_RECEIVED	2024-12-09	2025-02-01	1716.30	137.30	15.00	1868.60	buyer-17	approver-17	2024-12-14 12:00:00+00	2024-12-09 12:00:00+00	2024-12-29 12:00:00+00
40018	PO-SEED-0018	38018	34018	PARTIALLY_RECEIVED	2024-12-08	2025-02-02	1802.50	144.20	15.00	1961.70	buyer-18	approver-18	2024-12-13 12:00:00+00	2024-12-08 12:00:00+00	2024-12-28 12:00:00+00
40019	PO-SEED-0019	38019	34019	PARTIALLY_RECEIVED	2024-12-07	2025-02-03	1888.80	151.10	15.00	2054.90	buyer-19	approver-19	2024-12-12 12:00:00+00	2024-12-07 12:00:00+00	2024-12-27 12:00:00+00
40020	PO-SEED-0020	38020	34020	PARTIALLY_RECEIVED	2024-12-06	2025-02-04	1975.00	158.00	15.00	2148.00	buyer-20	approver-20	2024-12-11 12:00:00+00	2024-12-06 12:00:00+00	2024-12-26 12:00:00+00
\.


--
-- Data for Name: refunds; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.refunds (refund_id, payment_id, amount, reason, refund_status, processor_refund_id, idempotency_key, requested_at, processed_at) FROM stdin;
30001	28001	13.45	Generated partial refund for demonstration	COMPLETED	REFUND-0001	REFUND-IDEMP-0001	2025-01-12 12:00:00+00	2025-01-14 12:00:00+00
30002	28002	25.35	Generated partial refund for demonstration	COMPLETED	REFUND-0002	REFUND-IDEMP-0002	2025-01-11 12:00:00+00	2025-01-13 12:00:00+00
30003	28003	40.70	Generated partial refund for demonstration	COMPLETED	REFUND-0003	REFUND-IDEMP-0003	2025-01-10 12:00:00+00	2025-01-12 12:00:00+00
30004	28004	11.90	Generated partial refund for demonstration	COMPLETED	REFUND-0004	REFUND-IDEMP-0004	2025-01-09 12:00:00+00	2025-01-11 12:00:00+00
30005	28005	27.25	Generated partial refund for demonstration	COMPLETED	REFUND-0005	REFUND-IDEMP-0005	2025-01-08 12:00:00+00	2025-01-10 12:00:00+00
30006	28006	46.05	Generated partial refund for demonstration	COMPLETED	REFUND-0006	REFUND-IDEMP-0006	2025-01-07 12:00:00+00	2025-01-09 12:00:00+00
30007	28007	68.30	Generated partial refund for demonstration	COMPLETED	REFUND-0007	REFUND-IDEMP-0007	2025-01-06 12:00:00+00	2025-01-08 12:00:00+00
30008	28008	18.80	Generated partial refund for demonstration	COMPLETED	REFUND-0008	REFUND-IDEMP-0008	2025-01-05 12:00:00+00	2025-01-07 12:00:00+00
30009	28009	41.05	Generated partial refund for demonstration	COMPLETED	REFUND-0009	REFUND-IDEMP-0009	2025-01-04 12:00:00+00	2025-01-06 12:00:00+00
30010	28010	66.75	Generated partial refund for demonstration	COMPLETED	REFUND-0010	REFUND-IDEMP-0010	2025-01-03 12:00:00+00	2025-01-05 12:00:00+00
30011	28011	95.90	Generated partial refund for demonstration	COMPLETED	REFUND-0011	REFUND-IDEMP-0011	2025-01-02 12:00:00+00	2025-01-04 12:00:00+00
30012	28012	25.70	Generated partial refund for demonstration	COMPLETED	REFUND-0012	REFUND-IDEMP-0012	2025-01-01 12:00:00+00	2025-01-03 12:00:00+00
30013	28013	54.85	Generated partial refund for demonstration	COMPLETED	REFUND-0013	REFUND-IDEMP-0013	2024-12-31 12:00:00+00	2025-01-02 12:00:00+00
30014	28014	87.45	Generated partial refund for demonstration	COMPLETED	REFUND-0014	REFUND-IDEMP-0014	2024-12-30 12:00:00+00	2025-01-01 12:00:00+00
30015	28015	123.50	Generated partial refund for demonstration	COMPLETED	REFUND-0015	REFUND-IDEMP-0015	2024-12-29 12:00:00+00	2024-12-31 12:00:00+00
30016	28016	32.60	Generated partial refund for demonstration	COMPLETED	REFUND-0016	REFUND-IDEMP-0016	2024-12-28 12:00:00+00	2024-12-30 12:00:00+00
30017	28017	68.65	Generated partial refund for demonstration	COMPLETED	REFUND-0017	REFUND-IDEMP-0017	2024-12-27 12:00:00+00	2024-12-29 12:00:00+00
30018	28018	108.15	Generated partial refund for demonstration	COMPLETED	REFUND-0018	REFUND-IDEMP-0018	2024-12-26 12:00:00+00	2024-12-28 12:00:00+00
30019	28019	151.10	Generated partial refund for demonstration	COMPLETED	REFUND-0019	REFUND-IDEMP-0019	2024-12-25 12:00:00+00	2024-12-27 12:00:00+00
30020	28020	39.50	Generated partial refund for demonstration	COMPLETED	REFUND-0020	REFUND-IDEMP-0020	2024-12-24 12:00:00+00	2024-12-26 12:00:00+00
\.


--
-- Data for Name: regions; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.regions (region_id, region_name) FROM stdin;
1001	Region 01 Name01
1002	Region 02 Name02
1003	Region 03 Name03
1004	Region 04 Name04
1005	Region 05 Name05
1006	Region 06 Name06
1007	Region 07 Name07
1008	Region 08 Name08
1009	Region 09 Name09
1010	Region 10 Name10
1011	Region 11 Name11
1012	Region 12 Name12
1013	Region 13 Name13
1014	Region 14 Name14
1015	Region 15 Name15
1016	Region 16 Name16
1017	Region 17 Name17
1018	Region 18 Name18
1019	Region 19 Name19
1020	Region 20 Name20
\.


--
-- Data for Name: return_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.return_items (return_item_id, return_request_id, order_item_id, product_id, quantity, item_condition, disposition, refund_amount) FROM stdin;
44001	43001	26001	7001	1	Opened packaging; item in resalable condition	RESTOCK	6.73
44002	43002	26002	7002	1	Opened packaging; item in resalable condition	RESTOCK	8.45
44003	43003	26003	7003	1	Opened packaging; item in resalable condition	RESTOCK	10.18
44004	43004	26004	7004	1	Opened packaging; item in resalable condition	RESTOCK	11.90
44005	43005	26005	7005	1	Opened packaging; item in resalable condition	RESTOCK	13.63
44006	43006	26006	7006	1	Opened packaging; item in resalable condition	RESTOCK	15.35
44007	43007	26007	7007	1	Opened packaging; item in resalable condition	RESTOCK	17.08
44008	43008	26008	7008	1	Opened packaging; item in resalable condition	RESTOCK	18.80
44009	43009	26009	7009	1	Opened packaging; item in resalable condition	RESTOCK	20.53
44010	43010	26010	7010	1	Opened packaging; item in resalable condition	RESTOCK	22.25
44011	43011	26011	7011	1	Opened packaging; item in resalable condition	RESTOCK	23.98
44012	43012	26012	7012	1	Opened packaging; item in resalable condition	RESTOCK	25.70
44013	43013	26013	7013	1	Opened packaging; item in resalable condition	RESTOCK	27.43
44014	43014	26014	7014	1	Opened packaging; item in resalable condition	RESTOCK	29.15
44015	43015	26015	7015	1	Opened packaging; item in resalable condition	RESTOCK	30.88
44016	43016	26016	7016	1	Opened packaging; item in resalable condition	RESTOCK	32.60
44017	43017	26017	7017	1	Opened packaging; item in resalable condition	RESTOCK	34.33
44018	43018	26018	7018	1	Opened packaging; item in resalable condition	RESTOCK	36.05
44019	43019	26019	7019	1	Opened packaging; item in resalable condition	RESTOCK	37.78
44020	43020	26020	7020	1	Opened packaging; item in resalable condition	RESTOCK	39.50
\.


--
-- Data for Name: return_requests; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.return_requests (return_request_id, order_id, customer_id, return_reason, return_status, authorization_code, customer_notes, requested_at, authorized_at, received_at, completed_at) FROM stdin;
43001	25001	5001	DEFECTIVE	COMPLETED	RMA-SEED-0001	Generated customer return request	2025-01-06 12:00:00+00	2025-01-07 12:00:00+00	2025-01-11 12:00:00+00	2025-01-14 12:00:00+00
43002	25002	5002	WRONG_ITEM	COMPLETED	RMA-SEED-0002	Generated customer return request	2025-01-05 12:00:00+00	2025-01-06 12:00:00+00	2025-01-10 12:00:00+00	2025-01-13 12:00:00+00
43003	25003	5003	NOT_AS_DESCRIBED	COMPLETED	RMA-SEED-0003	Generated customer return request	2025-01-04 12:00:00+00	2025-01-05 12:00:00+00	2025-01-09 12:00:00+00	2025-01-12 12:00:00+00
43004	25004	5004	NO_LONGER_NEEDED	COMPLETED	RMA-SEED-0004	Generated customer return request	2025-01-03 12:00:00+00	2025-01-04 12:00:00+00	2025-01-08 12:00:00+00	2025-01-11 12:00:00+00
43005	25005	5005	OTHER	COMPLETED	RMA-SEED-0005	Generated customer return request	2025-01-02 12:00:00+00	2025-01-03 12:00:00+00	2025-01-07 12:00:00+00	2025-01-10 12:00:00+00
43006	25006	5006	DAMAGED	COMPLETED	RMA-SEED-0006	Generated customer return request	2025-01-01 12:00:00+00	2025-01-02 12:00:00+00	2025-01-06 12:00:00+00	2025-01-09 12:00:00+00
43007	25007	5007	DEFECTIVE	COMPLETED	RMA-SEED-0007	Generated customer return request	2024-12-31 12:00:00+00	2025-01-01 12:00:00+00	2025-01-05 12:00:00+00	2025-01-08 12:00:00+00
43008	25008	5008	WRONG_ITEM	COMPLETED	RMA-SEED-0008	Generated customer return request	2024-12-30 12:00:00+00	2024-12-31 12:00:00+00	2025-01-04 12:00:00+00	2025-01-07 12:00:00+00
43009	25009	5009	NOT_AS_DESCRIBED	COMPLETED	RMA-SEED-0009	Generated customer return request	2024-12-29 12:00:00+00	2024-12-30 12:00:00+00	2025-01-03 12:00:00+00	2025-01-06 12:00:00+00
43010	25010	5010	NO_LONGER_NEEDED	COMPLETED	RMA-SEED-0010	Generated customer return request	2024-12-28 12:00:00+00	2024-12-29 12:00:00+00	2025-01-02 12:00:00+00	2025-01-05 12:00:00+00
43011	25011	5011	OTHER	COMPLETED	RMA-SEED-0011	Generated customer return request	2024-12-27 12:00:00+00	2024-12-28 12:00:00+00	2025-01-01 12:00:00+00	2025-01-04 12:00:00+00
43012	25012	5012	DAMAGED	COMPLETED	RMA-SEED-0012	Generated customer return request	2024-12-26 12:00:00+00	2024-12-27 12:00:00+00	2024-12-31 12:00:00+00	2025-01-03 12:00:00+00
43013	25013	5013	DEFECTIVE	COMPLETED	RMA-SEED-0013	Generated customer return request	2024-12-25 12:00:00+00	2024-12-26 12:00:00+00	2024-12-30 12:00:00+00	2025-01-02 12:00:00+00
43014	25014	5014	WRONG_ITEM	COMPLETED	RMA-SEED-0014	Generated customer return request	2024-12-24 12:00:00+00	2024-12-25 12:00:00+00	2024-12-29 12:00:00+00	2025-01-01 12:00:00+00
43015	25015	5015	NOT_AS_DESCRIBED	COMPLETED	RMA-SEED-0015	Generated customer return request	2024-12-23 12:00:00+00	2024-12-24 12:00:00+00	2024-12-28 12:00:00+00	2024-12-31 12:00:00+00
43016	25016	5016	NO_LONGER_NEEDED	COMPLETED	RMA-SEED-0016	Generated customer return request	2024-12-22 12:00:00+00	2024-12-23 12:00:00+00	2024-12-27 12:00:00+00	2024-12-30 12:00:00+00
43017	25017	5017	OTHER	COMPLETED	RMA-SEED-0017	Generated customer return request	2024-12-21 12:00:00+00	2024-12-22 12:00:00+00	2024-12-26 12:00:00+00	2024-12-29 12:00:00+00
43018	25018	5018	DAMAGED	COMPLETED	RMA-SEED-0018	Generated customer return request	2024-12-20 12:00:00+00	2024-12-21 12:00:00+00	2024-12-25 12:00:00+00	2024-12-28 12:00:00+00
43019	25019	5019	DEFECTIVE	COMPLETED	RMA-SEED-0019	Generated customer return request	2024-12-19 12:00:00+00	2024-12-20 12:00:00+00	2024-12-24 12:00:00+00	2024-12-27 12:00:00+00
43020	25020	5020	WRONG_ITEM	COMPLETED	RMA-SEED-0020	Generated customer return request	2024-12-18 12:00:00+00	2024-12-19 12:00:00+00	2024-12-23 12:00:00+00	2024-12-26 12:00:00+00
\.


--
-- Data for Name: shipment_items; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.shipment_items (shipment_item_id, shipment_id, order_item_id, product_id, quantity) FROM stdin;
36001	35001	26001	7001	2
36002	35002	26002	7002	3
36003	35003	26003	7003	4
36004	35004	26004	7004	1
36005	35005	26005	7005	2
36006	35006	26006	7006	3
36007	35007	26007	7007	4
36008	35008	26008	7008	1
36009	35009	26009	7009	2
36010	35010	26010	7010	3
36011	35011	26011	7011	4
36012	35012	26012	7012	1
36013	35013	26013	7013	2
36014	35014	26014	7014	3
36015	35015	26015	7015	4
36016	35016	26016	7016	1
36017	35017	26017	7017	2
36018	35018	26018	7018	3
36019	35019	26019	7019	4
36020	35020	26020	7020	1
\.


--
-- Data for Name: shipments; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.shipments (shipment_id, order_id, warehouse_id, carrier_code, service_level, tracking_number, shipment_status, shipped_at, estimated_delivery_at, delivered_at, created_at, updated_at) FROM stdin;
35001	25001	34001	FEDEX	GROUND	TRACK-000001-0001	DELIVERED	2025-01-09 12:00:00+00	2025-01-13 12:00:00+00	2025-01-14 12:00:00+00	2025-01-07 12:00:00+00	2025-01-14 12:00:00+00
35002	25002	34002	UPS	GROUND	TRACK-000002-0002	DELIVERED	2025-01-08 12:00:00+00	2025-01-12 12:00:00+00	2025-01-13 12:00:00+00	2025-01-06 12:00:00+00	2025-01-13 12:00:00+00
35003	25003	34003	FEDEX	EXPRESS	TRACK-000003-0003	DELIVERED	2025-01-07 12:00:00+00	2025-01-11 12:00:00+00	2025-01-12 12:00:00+00	2025-01-05 12:00:00+00	2025-01-12 12:00:00+00
35004	25004	34004	UPS	GROUND	TRACK-000004-0004	DELIVERED	2025-01-06 12:00:00+00	2025-01-10 12:00:00+00	2025-01-11 12:00:00+00	2025-01-04 12:00:00+00	2025-01-11 12:00:00+00
35005	25005	34005	FEDEX	GROUND	TRACK-000005-0005	DELIVERED	2025-01-05 12:00:00+00	2025-01-09 12:00:00+00	2025-01-10 12:00:00+00	2025-01-03 12:00:00+00	2025-01-10 12:00:00+00
35006	25006	34006	UPS	EXPRESS	TRACK-000006-0006	DELIVERED	2025-01-04 12:00:00+00	2025-01-08 12:00:00+00	2025-01-09 12:00:00+00	2025-01-02 12:00:00+00	2025-01-09 12:00:00+00
35007	25007	34007	FEDEX	GROUND	TRACK-000007-0007	DELIVERED	2025-01-03 12:00:00+00	2025-01-07 12:00:00+00	2025-01-08 12:00:00+00	2025-01-01 12:00:00+00	2025-01-08 12:00:00+00
35008	25008	34008	UPS	GROUND	TRACK-000008-0008	DELIVERED	2025-01-02 12:00:00+00	2025-01-06 12:00:00+00	2025-01-07 12:00:00+00	2024-12-31 12:00:00+00	2025-01-07 12:00:00+00
35009	25009	34009	FEDEX	EXPRESS	TRACK-000009-0009	DELIVERED	2025-01-01 12:00:00+00	2025-01-05 12:00:00+00	2025-01-06 12:00:00+00	2024-12-30 12:00:00+00	2025-01-06 12:00:00+00
35010	25010	34010	UPS	GROUND	TRACK-000010-0010	DELIVERED	2024-12-31 12:00:00+00	2025-01-04 12:00:00+00	2025-01-05 12:00:00+00	2024-12-29 12:00:00+00	2025-01-05 12:00:00+00
35011	25011	34011	FEDEX	GROUND	TRACK-000011-0011	DELIVERED	2024-12-30 12:00:00+00	2025-01-03 12:00:00+00	2025-01-04 12:00:00+00	2024-12-28 12:00:00+00	2025-01-04 12:00:00+00
35012	25012	34012	UPS	EXPRESS	TRACK-000012-0012	DELIVERED	2024-12-29 12:00:00+00	2025-01-02 12:00:00+00	2025-01-03 12:00:00+00	2024-12-27 12:00:00+00	2025-01-03 12:00:00+00
35013	25013	34013	FEDEX	GROUND	TRACK-000013-0013	DELIVERED	2024-12-28 12:00:00+00	2025-01-01 12:00:00+00	2025-01-02 12:00:00+00	2024-12-26 12:00:00+00	2025-01-02 12:00:00+00
35014	25014	34014	UPS	GROUND	TRACK-000014-0014	DELIVERED	2024-12-27 12:00:00+00	2024-12-31 12:00:00+00	2025-01-01 12:00:00+00	2024-12-25 12:00:00+00	2025-01-01 12:00:00+00
35015	25015	34015	FEDEX	EXPRESS	TRACK-000015-0015	DELIVERED	2024-12-26 12:00:00+00	2024-12-30 12:00:00+00	2024-12-31 12:00:00+00	2024-12-24 12:00:00+00	2024-12-31 12:00:00+00
35016	25016	34016	UPS	GROUND	TRACK-000016-0016	DELIVERED	2024-12-25 12:00:00+00	2024-12-29 12:00:00+00	2024-12-30 12:00:00+00	2024-12-23 12:00:00+00	2024-12-30 12:00:00+00
35017	25017	34017	FEDEX	GROUND	TRACK-000017-0017	DELIVERED	2024-12-24 12:00:00+00	2024-12-28 12:00:00+00	2024-12-29 12:00:00+00	2024-12-22 12:00:00+00	2024-12-29 12:00:00+00
35018	25018	34018	UPS	EXPRESS	TRACK-000018-0018	DELIVERED	2024-12-23 12:00:00+00	2024-12-27 12:00:00+00	2024-12-28 12:00:00+00	2024-12-21 12:00:00+00	2024-12-28 12:00:00+00
35019	25019	34019	FEDEX	GROUND	TRACK-000019-0019	DELIVERED	2024-12-22 12:00:00+00	2024-12-26 12:00:00+00	2024-12-27 12:00:00+00	2024-12-20 12:00:00+00	2024-12-27 12:00:00+00
35020	25020	34020	UPS	GROUND	TRACK-000020-0020	DELIVERED	2024-12-21 12:00:00+00	2024-12-25 12:00:00+00	2024-12-26 12:00:00+00	2024-12-19 12:00:00+00	2024-12-26 12:00:00+00
\.


--
-- Data for Name: shopping_carts; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.shopping_carts (cart_id, customer_id, status, coupon_code, expires_at, created_at, updated_at) FROM stdin;
16001	5001	CHECKED_OUT	COUPON-001	2025-02-14 12:00:00+00	2025-01-14 12:00:00+00	2025-01-15 12:00:00+00
16002	5002	CHECKED_OUT	COUPON-002	2025-02-14 12:00:00+00	2025-01-13 12:00:00+00	2025-01-15 12:00:00+00
16003	5003	CHECKED_OUT	COUPON-003	2025-02-14 12:00:00+00	2025-01-12 12:00:00+00	2025-01-15 12:00:00+00
16004	5004	CHECKED_OUT	COUPON-004	2025-02-14 12:00:00+00	2025-01-11 12:00:00+00	2025-01-15 12:00:00+00
16005	5005	CHECKED_OUT	COUPON-005	2025-02-14 12:00:00+00	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
16006	5006	CHECKED_OUT	COUPON-006	2025-02-14 12:00:00+00	2025-01-09 12:00:00+00	2025-01-15 12:00:00+00
16007	5007	CHECKED_OUT	COUPON-007	2025-02-14 12:00:00+00	2025-01-08 12:00:00+00	2025-01-15 12:00:00+00
16008	5008	CHECKED_OUT	COUPON-008	2025-02-14 12:00:00+00	2025-01-07 12:00:00+00	2025-01-15 12:00:00+00
16009	5009	CHECKED_OUT	COUPON-009	2025-02-14 12:00:00+00	2025-01-06 12:00:00+00	2025-01-15 12:00:00+00
16010	5010	CHECKED_OUT	COUPON-010	2025-02-14 12:00:00+00	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
16011	5011	CHECKED_OUT	COUPON-011	2025-02-14 12:00:00+00	2025-01-04 12:00:00+00	2025-01-15 12:00:00+00
16012	5012	CHECKED_OUT	COUPON-012	2025-02-14 12:00:00+00	2025-01-03 12:00:00+00	2025-01-15 12:00:00+00
16013	5013	CHECKED_OUT	COUPON-013	2025-02-14 12:00:00+00	2025-01-02 12:00:00+00	2025-01-15 12:00:00+00
16014	5014	CHECKED_OUT	COUPON-014	2025-02-14 12:00:00+00	2025-01-01 12:00:00+00	2025-01-15 12:00:00+00
16015	5015	CHECKED_OUT	COUPON-015	2025-02-14 12:00:00+00	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
16016	5016	CHECKED_OUT	COUPON-016	2025-02-14 12:00:00+00	2024-12-30 12:00:00+00	2025-01-15 12:00:00+00
16017	5017	CHECKED_OUT	COUPON-017	2025-02-14 12:00:00+00	2024-12-29 12:00:00+00	2025-01-15 12:00:00+00
16018	5018	CHECKED_OUT	COUPON-018	2025-02-14 12:00:00+00	2024-12-28 12:00:00+00	2025-01-15 12:00:00+00
16019	5019	CHECKED_OUT	COUPON-019	2025-02-14 12:00:00+00	2024-12-27 12:00:00+00	2025-01-15 12:00:00+00
16020	5020	CHECKED_OUT	COUPON-020	2025-02-14 12:00:00+00	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: stock_movements; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.stock_movements (movement_id, inventory_id, movement_type, quantity, reference_type, reference_id, reason, performed_by, created_at) FROM stdin;
33001	8001	SALE	2	ORDER	25001	Generated stock movement	seed-loader	2024-12-15 12:00:00+00
33002	8002	SALE	3	ORDER	25002	Generated stock movement	seed-loader	2024-12-14 12:00:00+00
33003	8003	SALE	4	ORDER	25003	Generated stock movement	seed-loader	2024-12-13 12:00:00+00
33004	8004	SALE	1	ORDER	25004	Generated stock movement	seed-loader	2024-12-12 12:00:00+00
33005	8005	SALE	2	ORDER	25005	Generated stock movement	seed-loader	2024-12-11 12:00:00+00
33006	8006	SALE	3	ORDER	25006	Generated stock movement	seed-loader	2024-12-10 12:00:00+00
33007	8007	SALE	4	ORDER	25007	Generated stock movement	seed-loader	2024-12-09 12:00:00+00
33008	8008	SALE	1	ORDER	25008	Generated stock movement	seed-loader	2024-12-08 12:00:00+00
33009	8009	SALE	2	ORDER	25009	Generated stock movement	seed-loader	2024-12-07 12:00:00+00
33010	8010	SALE	3	ORDER	25010	Generated stock movement	seed-loader	2024-12-06 12:00:00+00
33011	8011	SALE	4	ORDER	25011	Generated stock movement	seed-loader	2024-12-05 12:00:00+00
33012	8012	SALE	1	ORDER	25012	Generated stock movement	seed-loader	2024-12-04 12:00:00+00
33013	8013	SALE	2	ORDER	25013	Generated stock movement	seed-loader	2024-12-03 12:00:00+00
33014	8014	SALE	3	ORDER	25014	Generated stock movement	seed-loader	2024-12-02 12:00:00+00
33015	8015	SALE	4	ORDER	25015	Generated stock movement	seed-loader	2024-12-01 12:00:00+00
33016	8016	SALE	1	ORDER	25016	Generated stock movement	seed-loader	2024-11-30 12:00:00+00
33017	8017	SALE	2	ORDER	25017	Generated stock movement	seed-loader	2024-11-29 12:00:00+00
33018	8018	SALE	3	ORDER	25018	Generated stock movement	seed-loader	2024-11-28 12:00:00+00
33019	8019	SALE	4	ORDER	25019	Generated stock movement	seed-loader	2024-11-27 12:00:00+00
33020	8020	SALE	1	ORDER	25020	Generated stock movement	seed-loader	2024-11-26 12:00:00+00
\.


--
-- Data for Name: supplier_products; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.supplier_products (supplier_product_id, supplier_id, product_id, supplier_sku, unit_cost, minimum_order_quantity, lead_time_days, active_flag, created_at, updated_at) FROM stdin;
39001	38001	7001	SUPSKU-0001	33.63	5	9	Y	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
39002	38002	7002	SUPSKU-0002	42.25	5	17	Y	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
39003	38003	7003	SUPSKU-0003	50.88	5	25	Y	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
39004	38004	7004	SUPSKU-0004	59.50	5	4	Y	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
39005	38005	7005	SUPSKU-0005	68.13	5	12	Y	2024-12-21 12:00:00+00	2025-01-15 12:00:00+00
39006	38006	7006	SUPSKU-0006	76.75	5	20	Y	2024-12-16 12:00:00+00	2025-01-15 12:00:00+00
39007	38007	7007	SUPSKU-0007	85.38	5	28	Y	2024-12-11 12:00:00+00	2025-01-15 12:00:00+00
39008	38008	7008	SUPSKU-0008	94.00	5	7	Y	2024-12-06 12:00:00+00	2025-01-15 12:00:00+00
39009	38009	7009	SUPSKU-0009	102.63	5	15	Y	2024-12-01 12:00:00+00	2025-01-15 12:00:00+00
39010	38010	7010	SUPSKU-0010	111.25	5	23	Y	2024-11-26 12:00:00+00	2025-01-15 12:00:00+00
39011	38011	7011	SUPSKU-0011	119.88	5	2	Y	2024-11-21 12:00:00+00	2025-01-15 12:00:00+00
39012	38012	7012	SUPSKU-0012	128.50	5	10	Y	2024-11-16 12:00:00+00	2025-01-15 12:00:00+00
39013	38013	7013	SUPSKU-0013	137.13	5	18	Y	2024-11-11 12:00:00+00	2025-01-15 12:00:00+00
39014	38014	7014	SUPSKU-0014	145.75	5	26	Y	2024-11-06 12:00:00+00	2025-01-15 12:00:00+00
39015	38015	7015	SUPSKU-0015	154.38	5	5	Y	2024-11-01 12:00:00+00	2025-01-15 12:00:00+00
39016	38016	7016	SUPSKU-0016	163.00	5	13	Y	2024-10-27 12:00:00+00	2025-01-15 12:00:00+00
39017	38017	7017	SUPSKU-0017	171.63	5	21	Y	2024-10-22 12:00:00+00	2025-01-15 12:00:00+00
39018	38018	7018	SUPSKU-0018	180.25	5	29	Y	2024-10-17 12:00:00+00	2025-01-15 12:00:00+00
39019	38019	7019	SUPSKU-0019	188.88	5	8	Y	2024-10-12 12:00:00+00	2025-01-15 12:00:00+00
39020	38020	7020	SUPSKU-0020	197.50	5	16	Y	2024-10-07 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: suppliers; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.suppliers (supplier_id, supplier_code, supplier_name, contact_name, contact_email, contact_phone, supplier_status, lead_time_days, payment_terms, created_at, updated_at) FROM stdin;
38001	SUP-001	Supplier 01 Name01	Name01 Name01	supplier01@example.test	+1-555-2001	ACTIVE	9	NET 45	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
38002	SUP-002	Supplier 02 Name02	Name02 Name02	supplier02@example.test	+1-555-2002	ACTIVE	17	NET 30	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
38003	SUP-003	Supplier 03 Name03	Name03 Name03	supplier03@example.test	+1-555-2003	ACTIVE	25	NET 45	2024-12-16 12:00:00+00	2025-01-15 12:00:00+00
38004	SUP-004	Supplier 04 Name04	Name04 Name04	supplier04@example.test	+1-555-2004	ACTIVE	4	NET 30	2024-12-06 12:00:00+00	2025-01-15 12:00:00+00
38005	SUP-005	Supplier 05 Name05	Name05 Name05	supplier05@example.test	+1-555-2005	ACTIVE	12	NET 45	2024-11-26 12:00:00+00	2025-01-15 12:00:00+00
38006	SUP-006	Supplier 06 Name06	Name06 Name06	supplier06@example.test	+1-555-2006	ACTIVE	20	NET 30	2024-11-16 12:00:00+00	2025-01-15 12:00:00+00
38007	SUP-007	Supplier 07 Name07	Name07 Name07	supplier07@example.test	+1-555-2007	ACTIVE	28	NET 45	2024-11-06 12:00:00+00	2025-01-15 12:00:00+00
38008	SUP-008	Supplier 08 Name08	Name08 Name08	supplier08@example.test	+1-555-2008	ACTIVE	7	NET 30	2024-10-27 12:00:00+00	2025-01-15 12:00:00+00
38009	SUP-009	Supplier 09 Name09	Name09 Name09	supplier09@example.test	+1-555-2009	ACTIVE	15	NET 45	2024-10-17 12:00:00+00	2025-01-15 12:00:00+00
38010	SUP-010	Supplier 10 Name10	Name10 Name10	supplier10@example.test	+1-555-2010	ACTIVE	23	NET 30	2024-10-07 12:00:00+00	2025-01-15 12:00:00+00
38011	SUP-011	Supplier 11 Name11	Name11 Name11	supplier11@example.test	+1-555-2011	ACTIVE	2	NET 45	2024-09-27 12:00:00+00	2025-01-15 12:00:00+00
38012	SUP-012	Supplier 12 Name12	Name12 Name12	supplier12@example.test	+1-555-2012	ACTIVE	10	NET 30	2024-09-17 12:00:00+00	2025-01-15 12:00:00+00
38013	SUP-013	Supplier 13 Name13	Name13 Name13	supplier13@example.test	+1-555-2013	ACTIVE	18	NET 45	2024-09-07 12:00:00+00	2025-01-15 12:00:00+00
38014	SUP-014	Supplier 14 Name14	Name14 Name14	supplier14@example.test	+1-555-2014	ACTIVE	26	NET 30	2024-08-28 12:00:00+00	2025-01-15 12:00:00+00
38015	SUP-015	Supplier 15 Name15	Name15 Name15	supplier15@example.test	+1-555-2015	ACTIVE	5	NET 45	2024-08-18 12:00:00+00	2025-01-15 12:00:00+00
38016	SUP-016	Supplier 16 Name16	Name16 Name16	supplier16@example.test	+1-555-2016	ACTIVE	13	NET 30	2024-08-08 12:00:00+00	2025-01-15 12:00:00+00
38017	SUP-017	Supplier 17 Name17	Name17 Name17	supplier17@example.test	+1-555-2017	ACTIVE	21	NET 45	2024-07-29 12:00:00+00	2025-01-15 12:00:00+00
38018	SUP-018	Supplier 18 Name18	Name18 Name18	supplier18@example.test	+1-555-2018	ACTIVE	29	NET 30	2024-07-19 12:00:00+00	2025-01-15 12:00:00+00
38019	SUP-019	Supplier 19 Name19	Name19 Name19	supplier19@example.test	+1-555-2019	ACTIVE	8	NET 45	2024-07-09 12:00:00+00	2025-01-15 12:00:00+00
38020	SUP-020	Supplier 20 Name20	Name20 Name20	supplier20@example.test	+1-555-2020	ACTIVE	16	NET 30	2024-06-29 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Data for Name: warehouses; Type: TABLE DATA; Schema: ecomm; Owner: -
--

COPY ecomm.warehouses (warehouse_id, warehouse_code, warehouse_name, location, capacity, status, created_at, updated_at) FROM stdin;
34001	WH-001	Warehouse 01 Name01	Name01, Name01	1037	ACTIVE	2025-01-10 12:00:00+00	2025-01-15 12:00:00+00
34002	WH-002	Warehouse 02 Name02	Name02, Name02	1074	ACTIVE	2025-01-05 12:00:00+00	2025-01-15 12:00:00+00
34003	WH-003	Warehouse 03 Name03	Name03, Name03	1111	ACTIVE	2024-12-31 12:00:00+00	2025-01-15 12:00:00+00
34004	WH-004	Warehouse 04 Name04	Name04, Name04	1148	ACTIVE	2024-12-26 12:00:00+00	2025-01-15 12:00:00+00
34005	WH-005	Warehouse 05 Name05	Name05, Name05	1185	ACTIVE	2024-12-21 12:00:00+00	2025-01-15 12:00:00+00
34006	WH-006	Warehouse 06 Name06	Name06, Name06	1222	ACTIVE	2024-12-16 12:00:00+00	2025-01-15 12:00:00+00
34007	WH-007	Warehouse 07 Name07	Name07, Name07	1259	ACTIVE	2024-12-11 12:00:00+00	2025-01-15 12:00:00+00
34008	WH-008	Warehouse 08 Name08	Name08, Name08	1296	ACTIVE	2024-12-06 12:00:00+00	2025-01-15 12:00:00+00
34009	WH-009	Warehouse 09 Name09	Name09, Name09	1333	ACTIVE	2024-12-01 12:00:00+00	2025-01-15 12:00:00+00
34010	WH-010	Warehouse 10 Name10	Name10, Name10	1370	ACTIVE	2024-11-26 12:00:00+00	2025-01-15 12:00:00+00
34011	WH-011	Warehouse 11 Name11	Name11, Name11	1407	ACTIVE	2024-11-21 12:00:00+00	2025-01-15 12:00:00+00
34012	WH-012	Warehouse 12 Name12	Name12, Name12	1444	ACTIVE	2024-11-16 12:00:00+00	2025-01-15 12:00:00+00
34013	WH-013	Warehouse 13 Name13	Name13, Name13	1481	ACTIVE	2024-11-11 12:00:00+00	2025-01-15 12:00:00+00
34014	WH-014	Warehouse 14 Name14	Name14, Name14	1518	ACTIVE	2024-11-06 12:00:00+00	2025-01-15 12:00:00+00
34015	WH-015	Warehouse 15 Name15	Name15, Name15	1555	ACTIVE	2024-11-01 12:00:00+00	2025-01-15 12:00:00+00
34016	WH-016	Warehouse 16 Name16	Name16, Name16	1592	ACTIVE	2024-10-27 12:00:00+00	2025-01-15 12:00:00+00
34017	WH-017	Warehouse 17 Name17	Name17, Name17	1629	ACTIVE	2024-10-22 12:00:00+00	2025-01-15 12:00:00+00
34018	WH-018	Warehouse 18 Name18	Name18, Name18	1666	ACTIVE	2024-10-17 12:00:00+00	2025-01-15 12:00:00+00
34019	WH-019	Warehouse 19 Name19	Name19, Name19	1703	ACTIVE	2024-10-12 12:00:00+00	2025-01-15 12:00:00+00
34020	WH-020	Warehouse 20 Name20	Name20, Name20	1740	ACTIVE	2024-10-07 12:00:00+00	2025-01-15 12:00:00+00
\.


--
-- Name: audit_event_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.audit_event_seq', 45020, true);


--
-- Name: carrier_event_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.carrier_event_seq', 37040, true);


--
-- Name: cart_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.cart_item_seq', 17040, true);


--
-- Name: category_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.category_seq', 6020, true);


--
-- Name: coupon_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.coupon_seq', 24040, true);


--
-- Name: customer_address_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.customer_address_seq', 14020, true);


--
-- Name: customer_preference_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.customer_preference_seq', 15020, true);


--
-- Name: customer_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.customer_seq', 5021, true);


--
-- Name: department_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.department_seq', 3040, true);


--
-- Name: employees2_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.employees2_seq', 3, false);


--
-- Name: employees_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.employees_seq', 4040, true);


--
-- Name: fraud_review_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.fraud_review_seq', 31020, true);


--
-- Name: goods_receipt_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.goods_receipt_seq', 42040, true);


--
-- Name: inventory_audit_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.inventory_audit_seq', 46020, true);


--
-- Name: inventory_reservation_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.inventory_reservation_seq', 32040, true);


--
-- Name: inventory_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.inventory_seq', 8021, true);


--
-- Name: location_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.location_seq', 2020, true);


--
-- Name: loyalty_account_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.loyalty_account_seq', 18040, true);


--
-- Name: loyalty_transaction_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.loyalty_transaction_seq', 19040, true);


--
-- Name: order_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.order_item_seq', 26023, true);


--
-- Name: order_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.order_seq', 25025, true);


--
-- Name: order_status_history_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.order_status_history_seq', 27040, true);


--
-- Name: payment_attempt_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.payment_attempt_seq', 29040, true);


--
-- Name: payment_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.payment_seq', 28022, true);


--
-- Name: price_list_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.price_list_item_seq', 21040, true);


--
-- Name: price_list_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.price_list_seq', 20040, true);


--
-- Name: product_attribute_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.product_attribute_seq', 9020, true);


--
-- Name: product_attribute_value_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.product_attribute_value_seq', 10020, true);


--
-- Name: product_bundle_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.product_bundle_item_seq', 12020, true);


--
-- Name: product_bundle_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.product_bundle_seq', 11020, true);


--
-- Name: product_image_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.product_image_seq', 13020, true);


--
-- Name: product_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.product_seq', 7021, true);


--
-- Name: promotion_rule_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.promotion_rule_seq', 23040, true);


--
-- Name: promotion_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.promotion_seq', 22040, true);


--
-- Name: purchase_order_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.purchase_order_item_seq', 41040, true);


--
-- Name: purchase_order_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.purchase_order_seq', 40040, true);


--
-- Name: refund_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.refund_seq', 30040, true);


--
-- Name: region_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.region_seq', 1020, true);


--
-- Name: return_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.return_item_seq', 44040, true);


--
-- Name: return_request_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.return_request_seq', 43023, true);


--
-- Name: shipment_item_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.shipment_item_seq', 36040, true);


--
-- Name: shipment_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.shipment_seq', 35040, true);


--
-- Name: shopping_cart_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.shopping_cart_seq', 16040, true);


--
-- Name: stock_movement_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.stock_movement_seq', 33040, true);


--
-- Name: supplier_product_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.supplier_product_seq', 39040, true);


--
-- Name: supplier_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.supplier_seq', 38040, true);


--
-- Name: warehouse_seq; Type: SEQUENCE SET; Schema: ecomm; Owner: -
--

SELECT pg_catalog.setval('ecomm.warehouse_seq', 34040, true);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (audit_event_id);


--
-- Name: carrier_events carrier_events_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.carrier_events
    ADD CONSTRAINT carrier_events_pkey PRIMARY KEY (carrier_event_id);


--
-- Name: cart_items cart_items_cart_product_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.cart_items
    ADD CONSTRAINT cart_items_cart_product_key UNIQUE (cart_id, product_id);


--
-- Name: cart_items cart_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.cart_items
    ADD CONSTRAINT cart_items_pkey PRIMARY KEY (cart_item_id);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (category_id);


--
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (country_id);


--
-- Name: coupons coupons_code_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.coupons
    ADD CONSTRAINT coupons_code_key UNIQUE (code);


--
-- Name: coupons coupons_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.coupons
    ADD CONSTRAINT coupons_pkey PRIMARY KEY (coupon_id);


--
-- Name: customer_addresses customer_addresses_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customer_addresses
    ADD CONSTRAINT customer_addresses_pkey PRIMARY KEY (address_id);


--
-- Name: customer_preferences customer_preferences_customer_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customer_preferences
    ADD CONSTRAINT customer_preferences_customer_key UNIQUE (customer_id, preference_key);


--
-- Name: customer_preferences customer_preferences_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customer_preferences
    ADD CONSTRAINT customer_preferences_pkey PRIMARY KEY (preference_id);


--
-- Name: customers customers_email_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customers
    ADD CONSTRAINT customers_email_key UNIQUE (email);


--
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (customer_id);


--
-- Name: departments departments_name_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.departments
    ADD CONSTRAINT departments_name_key UNIQUE (department_name);


--
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);


--
-- Name: employees employees_email_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.employees
    ADD CONSTRAINT employees_email_key UNIQUE (email);


--
-- Name: employees employees_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.employees
    ADD CONSTRAINT employees_pkey PRIMARY KEY (employee_id);


--
-- Name: fraud_review_queue fraud_review_queue_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.fraud_review_queue
    ADD CONSTRAINT fraud_review_queue_pkey PRIMARY KEY (fraud_review_id);


--
-- Name: goods_receipts goods_receipts_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.goods_receipts
    ADD CONSTRAINT goods_receipts_pkey PRIMARY KEY (goods_receipt_id);


--
-- Name: goods_receipts goods_receipts_reference_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.goods_receipts
    ADD CONSTRAINT goods_receipts_reference_key UNIQUE (receipt_reference);


--
-- Name: inventory_audit_log inventory_audit_log_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory_audit_log
    ADD CONSTRAINT inventory_audit_log_pkey PRIMARY KEY (audit_id);


--
-- Name: inventory inventory_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory
    ADD CONSTRAINT inventory_pkey PRIMARY KEY (inventory_id);


--
-- Name: inventory_reservations inventory_reservations_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory_reservations
    ADD CONSTRAINT inventory_reservations_pkey PRIMARY KEY (reservation_id);


--
-- Name: jobs jobs_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.jobs
    ADD CONSTRAINT jobs_pkey PRIMARY KEY (job_id);


--
-- Name: locations locations_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.locations
    ADD CONSTRAINT locations_pkey PRIMARY KEY (location_id);


--
-- Name: loyalty_accounts loyalty_accounts_customer_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_accounts
    ADD CONSTRAINT loyalty_accounts_customer_key UNIQUE (customer_id);


--
-- Name: loyalty_accounts loyalty_accounts_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_accounts
    ADD CONSTRAINT loyalty_accounts_pkey PRIMARY KEY (loyalty_account_id);


--
-- Name: loyalty_transactions loyalty_transactions_customer_reference_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_transactions
    ADD CONSTRAINT loyalty_transactions_customer_reference_key UNIQUE (customer_id, external_reference);


--
-- Name: loyalty_transactions loyalty_transactions_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_transactions
    ADD CONSTRAINT loyalty_transactions_pkey PRIMARY KEY (loyalty_transaction_id);


--
-- Name: order_items order_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.order_items
    ADD CONSTRAINT order_items_pkey PRIMARY KEY (order_item_id);


--
-- Name: order_status_history order_status_history_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.order_status_history
    ADD CONSTRAINT order_status_history_pkey PRIMARY KEY (history_id);


--
-- Name: orders orders_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (order_id);


--
-- Name: payment_attempts payment_attempts_idempotency_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payment_attempts
    ADD CONSTRAINT payment_attempts_idempotency_key UNIQUE (idempotency_key);


--
-- Name: payment_attempts payment_attempts_payment_attempt_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payment_attempts
    ADD CONSTRAINT payment_attempts_payment_attempt_key UNIQUE (payment_id, attempt_number);


--
-- Name: payment_attempts payment_attempts_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payment_attempts
    ADD CONSTRAINT payment_attempts_pkey PRIMARY KEY (payment_attempt_id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (payment_id);


--
-- Name: price_list_items price_list_items_list_product_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.price_list_items
    ADD CONSTRAINT price_list_items_list_product_key UNIQUE (price_list_id, product_id);


--
-- Name: price_list_items price_list_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.price_list_items
    ADD CONSTRAINT price_list_items_pkey PRIMARY KEY (price_list_item_id);


--
-- Name: price_lists price_lists_name_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.price_lists
    ADD CONSTRAINT price_lists_name_key UNIQUE (name);


--
-- Name: price_lists price_lists_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.price_lists
    ADD CONSTRAINT price_lists_pkey PRIMARY KEY (price_list_id);


--
-- Name: product_attribute_values product_attribute_values_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_attribute_values
    ADD CONSTRAINT product_attribute_values_pkey PRIMARY KEY (value_id);


--
-- Name: product_attribute_values product_attribute_values_product_attribute_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_attribute_values
    ADD CONSTRAINT product_attribute_values_product_attribute_key UNIQUE (product_id, attribute_id);


--
-- Name: product_attributes product_attributes_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_attributes
    ADD CONSTRAINT product_attributes_pkey PRIMARY KEY (attribute_id);


--
-- Name: product_bundle_items product_bundle_items_bundle_product_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_bundle_items
    ADD CONSTRAINT product_bundle_items_bundle_product_key UNIQUE (bundle_id, product_id);


--
-- Name: product_bundle_items product_bundle_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_bundle_items
    ADD CONSTRAINT product_bundle_items_pkey PRIMARY KEY (bundle_item_id);


--
-- Name: product_bundles product_bundles_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_bundles
    ADD CONSTRAINT product_bundles_pkey PRIMARY KEY (bundle_id);


--
-- Name: product_images product_images_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_images
    ADD CONSTRAINT product_images_pkey PRIMARY KEY (image_id);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (product_id);


--
-- Name: products products_sku_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.products
    ADD CONSTRAINT products_sku_key UNIQUE (sku);


--
-- Name: promotion_rules promotion_rules_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.promotion_rules
    ADD CONSTRAINT promotion_rules_pkey PRIMARY KEY (promotion_rule_id);


--
-- Name: promotions promotions_name_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.promotions
    ADD CONSTRAINT promotions_name_key UNIQUE (name);


--
-- Name: promotions promotions_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.promotions
    ADD CONSTRAINT promotions_pkey PRIMARY KEY (promotion_id);


--
-- Name: purchase_order_items purchase_order_items_order_product_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_order_items
    ADD CONSTRAINT purchase_order_items_order_product_key UNIQUE (purchase_order_id, supplier_product_id);


--
-- Name: purchase_order_items purchase_order_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_order_items
    ADD CONSTRAINT purchase_order_items_pkey PRIMARY KEY (purchase_order_item_id);


--
-- Name: purchase_orders purchase_orders_number_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_orders
    ADD CONSTRAINT purchase_orders_number_key UNIQUE (po_number);


--
-- Name: purchase_orders purchase_orders_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_orders
    ADD CONSTRAINT purchase_orders_pkey PRIMARY KEY (purchase_order_id);


--
-- Name: refunds refunds_idempotency_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.refunds
    ADD CONSTRAINT refunds_idempotency_key UNIQUE (idempotency_key);


--
-- Name: refunds refunds_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.refunds
    ADD CONSTRAINT refunds_pkey PRIMARY KEY (refund_id);


--
-- Name: regions regions_name_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.regions
    ADD CONSTRAINT regions_name_key UNIQUE (region_name);


--
-- Name: regions regions_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.regions
    ADD CONSTRAINT regions_pkey PRIMARY KEY (region_id);


--
-- Name: return_items return_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_items
    ADD CONSTRAINT return_items_pkey PRIMARY KEY (return_item_id);


--
-- Name: return_items return_items_request_order_item_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_items
    ADD CONSTRAINT return_items_request_order_item_key UNIQUE (return_request_id, order_item_id);


--
-- Name: return_requests return_requests_authorization_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_requests
    ADD CONSTRAINT return_requests_authorization_key UNIQUE (authorization_code);


--
-- Name: return_requests return_requests_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_requests
    ADD CONSTRAINT return_requests_pkey PRIMARY KEY (return_request_id);


--
-- Name: shipment_items shipment_items_order_item_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipment_items
    ADD CONSTRAINT shipment_items_order_item_key UNIQUE (order_item_id);


--
-- Name: shipment_items shipment_items_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipment_items
    ADD CONSTRAINT shipment_items_pkey PRIMARY KEY (shipment_item_id);


--
-- Name: shipments shipments_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipments
    ADD CONSTRAINT shipments_pkey PRIMARY KEY (shipment_id);


--
-- Name: shipments shipments_tracking_number_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipments
    ADD CONSTRAINT shipments_tracking_number_key UNIQUE (tracking_number);


--
-- Name: shopping_carts shopping_carts_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shopping_carts
    ADD CONSTRAINT shopping_carts_pkey PRIMARY KEY (cart_id);


--
-- Name: stock_movements stock_movements_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.stock_movements
    ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (movement_id);


--
-- Name: supplier_products supplier_products_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.supplier_products
    ADD CONSTRAINT supplier_products_pkey PRIMARY KEY (supplier_product_id);


--
-- Name: supplier_products supplier_products_supplier_product_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.supplier_products
    ADD CONSTRAINT supplier_products_supplier_product_key UNIQUE (supplier_id, product_id);


--
-- Name: supplier_products supplier_products_supplier_sku_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.supplier_products
    ADD CONSTRAINT supplier_products_supplier_sku_key UNIQUE (supplier_id, supplier_sku);


--
-- Name: suppliers suppliers_code_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.suppliers
    ADD CONSTRAINT suppliers_code_key UNIQUE (supplier_code);


--
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (supplier_id);


--
-- Name: warehouses warehouses_code_key; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.warehouses
    ADD CONSTRAINT warehouses_code_key UNIQUE (warehouse_code);


--
-- Name: warehouses warehouses_pkey; Type: CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.warehouses
    ADD CONSTRAINT warehouses_pkey PRIMARY KEY (warehouse_id);


--
-- Name: audit_events_correlation_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX audit_events_correlation_idx ON ecomm.audit_events USING btree (correlation_id) WHERE (correlation_id IS NOT NULL);


--
-- Name: audit_events_entity_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX audit_events_entity_idx ON ecomm.audit_events USING btree (upper((entity_type)::text), entity_id, occurred_at DESC);


--
-- Name: audit_events_occurred_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX audit_events_occurred_idx ON ecomm.audit_events USING btree (occurred_at DESC, audit_event_id DESC);


--
-- Name: audit_events_type_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX audit_events_type_idx ON ecomm.audit_events USING btree (upper((event_type)::text), occurred_at DESC);


--
-- Name: carrier_events_shipment_time_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX carrier_events_shipment_time_idx ON ecomm.carrier_events USING btree (shipment_id, event_time, carrier_event_id);


--
-- Name: cart_items_cart_order_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX cart_items_cart_order_idx ON ecomm.cart_items USING btree (cart_id, cart_item_id);


--
-- Name: cart_items_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX cart_items_product_idx ON ecomm.cart_items USING btree (product_id);


--
-- Name: countries_region_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX countries_region_idx ON ecomm.countries USING btree (region_id);


--
-- Name: coupons_code_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX coupons_code_ci_uq ON ecomm.coupons USING btree (upper((code)::text));


--
-- Name: coupons_promotion_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX coupons_promotion_idx ON ecomm.coupons USING btree (promotion_id);


--
-- Name: customer_addresses_customer_sort_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX customer_addresses_customer_sort_idx ON ecomm.customer_addresses USING btree (customer_id, is_default DESC, created_at, address_id);


--
-- Name: customer_addresses_default_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX customer_addresses_default_uq ON ecomm.customer_addresses USING btree (customer_id) WHERE (is_default = 'Y'::bpchar);


--
-- Name: departments_location_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX departments_location_idx ON ecomm.departments USING btree (location_id);


--
-- Name: employees_department_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX employees_department_idx ON ecomm.employees USING btree (department_id);


--
-- Name: employees_job_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX employees_job_idx ON ecomm.employees USING btree (job_id);


--
-- Name: employees_manager_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX employees_manager_idx ON ecomm.employees USING btree (manager_id);


--
-- Name: goods_receipts_order_item_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX goods_receipts_order_item_idx ON ecomm.goods_receipts USING btree (purchase_order_item_id);


--
-- Name: goods_receipts_order_received_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX goods_receipts_order_received_idx ON ecomm.goods_receipts USING btree (purchase_order_id, received_at, goods_receipt_id);


--
-- Name: goods_receipts_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX goods_receipts_product_idx ON ecomm.goods_receipts USING btree (product_id);


--
-- Name: inventory_audit_log_inventory_changed_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX inventory_audit_log_inventory_changed_idx ON ecomm.inventory_audit_log USING btree (inventory_id, changed_at DESC, audit_id DESC);


--
-- Name: inventory_reservations_active_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX inventory_reservations_active_uq ON ecomm.inventory_reservations USING btree (inventory_id, order_id) WHERE ((status)::text = 'ACTIVE'::text);


--
-- Name: inventory_reservations_inventory_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX inventory_reservations_inventory_status_idx ON ecomm.inventory_reservations USING btree (inventory_id, status);


--
-- Name: inventory_reservations_order_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX inventory_reservations_order_status_idx ON ecomm.inventory_reservations USING btree (order_id, status);


--
-- Name: locations_country_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX locations_country_idx ON ecomm.locations USING btree (country_id);


--
-- Name: loyalty_transactions_account_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX loyalty_transactions_account_idx ON ecomm.loyalty_transactions USING btree (loyalty_account_id);


--
-- Name: loyalty_transactions_customer_created_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX loyalty_transactions_customer_created_idx ON ecomm.loyalty_transactions USING btree (customer_id, created_at DESC, loyalty_transaction_id DESC);


--
-- Name: order_status_history_order_changed_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX order_status_history_order_changed_idx ON ecomm.order_status_history USING btree (order_id, changed_at DESC, history_id DESC);


--
-- Name: payment_attempts_payment_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX payment_attempts_payment_idx ON ecomm.payment_attempts USING btree (payment_id, attempt_number);


--
-- Name: price_list_items_product_effective_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX price_list_items_product_effective_idx ON ecomm.price_list_items USING btree (product_id, minimum_quantity DESC, valid_from, valid_to, price_list_id);


--
-- Name: price_lists_effective_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX price_lists_effective_idx ON ecomm.price_lists USING btree (is_active, priority DESC, valid_from, valid_to);


--
-- Name: price_lists_name_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX price_lists_name_ci_uq ON ecomm.price_lists USING btree (upper((name)::text));


--
-- Name: product_attribute_values_attribute_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX product_attribute_values_attribute_idx ON ecomm.product_attribute_values USING btree (attribute_id);


--
-- Name: product_attributes_name_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX product_attributes_name_ci_uq ON ecomm.product_attributes USING btree (upper((attribute_name)::text));


--
-- Name: product_bundle_items_bundle_order_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX product_bundle_items_bundle_order_idx ON ecomm.product_bundle_items USING btree (bundle_id, bundle_item_id);


--
-- Name: product_bundle_items_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX product_bundle_items_product_idx ON ecomm.product_bundle_items USING btree (product_id);


--
-- Name: product_bundles_name_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX product_bundles_name_ci_uq ON ecomm.product_bundles USING btree (upper((bundle_name)::text));


--
-- Name: product_images_primary_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX product_images_primary_uq ON ecomm.product_images USING btree (product_id) WHERE (is_primary = 'Y'::bpchar);


--
-- Name: product_images_product_sort_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX product_images_product_sort_idx ON ecomm.product_images USING btree (product_id, is_primary DESC, sort_order, image_id);


--
-- Name: promotion_rules_promotion_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX promotion_rules_promotion_idx ON ecomm.promotion_rules USING btree (promotion_id, promotion_rule_id);


--
-- Name: promotions_effective_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX promotions_effective_idx ON ecomm.promotions USING btree (is_active, priority DESC, valid_from, valid_to);


--
-- Name: promotions_name_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX promotions_name_ci_uq ON ecomm.promotions USING btree (upper((name)::text));


--
-- Name: purchase_order_items_order_order_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX purchase_order_items_order_order_idx ON ecomm.purchase_order_items USING btree (purchase_order_id, purchase_order_item_id);


--
-- Name: purchase_order_items_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX purchase_order_items_product_idx ON ecomm.purchase_order_items USING btree (product_id);


--
-- Name: purchase_order_items_supplier_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX purchase_order_items_supplier_product_idx ON ecomm.purchase_order_items USING btree (supplier_product_id);


--
-- Name: purchase_orders_supplier_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX purchase_orders_supplier_status_idx ON ecomm.purchase_orders USING btree (supplier_id, purchase_order_status);


--
-- Name: purchase_orders_warehouse_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX purchase_orders_warehouse_status_idx ON ecomm.purchase_orders USING btree (warehouse_id, purchase_order_status);


--
-- Name: refunds_payment_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX refunds_payment_status_idx ON ecomm.refunds USING btree (payment_id, refund_status);


--
-- Name: return_items_order_item_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX return_items_order_item_idx ON ecomm.return_items USING btree (order_item_id);


--
-- Name: return_items_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX return_items_product_idx ON ecomm.return_items USING btree (product_id);


--
-- Name: return_items_request_disposition_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX return_items_request_disposition_idx ON ecomm.return_items USING btree (return_request_id, disposition, return_item_id);


--
-- Name: return_requests_customer_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX return_requests_customer_status_idx ON ecomm.return_requests USING btree (customer_id, return_status);


--
-- Name: return_requests_order_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX return_requests_order_status_idx ON ecomm.return_requests USING btree (order_id, return_status);


--
-- Name: shipment_items_product_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX shipment_items_product_idx ON ecomm.shipment_items USING btree (product_id);


--
-- Name: shipment_items_shipment_order_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX shipment_items_shipment_order_idx ON ecomm.shipment_items USING btree (shipment_id, shipment_item_id);


--
-- Name: shipments_carrier_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX shipments_carrier_status_idx ON ecomm.shipments USING btree (upper((carrier_code)::text), shipment_status);


--
-- Name: shipments_order_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX shipments_order_status_idx ON ecomm.shipments USING btree (order_id, shipment_status);


--
-- Name: shipments_warehouse_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX shipments_warehouse_status_idx ON ecomm.shipments USING btree (warehouse_id, shipment_status);


--
-- Name: shopping_carts_active_customer_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX shopping_carts_active_customer_uq ON ecomm.shopping_carts USING btree (customer_id) WHERE ((status)::text = 'ACTIVE'::text);


--
-- Name: shopping_carts_customer_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX shopping_carts_customer_status_idx ON ecomm.shopping_carts USING btree (customer_id, status);


--
-- Name: stock_movements_inventory_created_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX stock_movements_inventory_created_idx ON ecomm.stock_movements USING btree (inventory_id, created_at DESC, movement_id DESC);


--
-- Name: supplier_products_product_active_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX supplier_products_product_active_idx ON ecomm.supplier_products USING btree (product_id, active_flag);


--
-- Name: supplier_products_sku_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX supplier_products_sku_ci_uq ON ecomm.supplier_products USING btree (supplier_id, upper((supplier_sku)::text));


--
-- Name: suppliers_code_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX suppliers_code_ci_uq ON ecomm.suppliers USING btree (upper((supplier_code)::text));


--
-- Name: suppliers_email_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX suppliers_email_ci_uq ON ecomm.suppliers USING btree (upper((contact_email)::text));


--
-- Name: suppliers_status_name_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX suppliers_status_name_idx ON ecomm.suppliers USING btree (supplier_status, upper((supplier_name)::text));


--
-- Name: warehouses_code_ci_uq; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE UNIQUE INDEX warehouses_code_ci_uq ON ecomm.warehouses USING btree (upper((warehouse_code)::text));


--
-- Name: warehouses_status_idx; Type: INDEX; Schema: ecomm; Owner: -
--

CREATE INDEX warehouses_status_idx ON ecomm.warehouses USING btree (status);


--
-- Name: carrier_events carrier_events_shipment_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.carrier_events
    ADD CONSTRAINT carrier_events_shipment_fk FOREIGN KEY (shipment_id) REFERENCES ecomm.shipments(shipment_id);


--
-- Name: cart_items cart_items_cart_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.cart_items
    ADD CONSTRAINT cart_items_cart_fk FOREIGN KEY (cart_id) REFERENCES ecomm.shopping_carts(cart_id);


--
-- Name: cart_items cart_items_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.cart_items
    ADD CONSTRAINT cart_items_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: countries countries_region_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.countries
    ADD CONSTRAINT countries_region_fk FOREIGN KEY (region_id) REFERENCES ecomm.regions(region_id);


--
-- Name: coupons coupons_promotion_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.coupons
    ADD CONSTRAINT coupons_promotion_fk FOREIGN KEY (promotion_id) REFERENCES ecomm.promotions(promotion_id);


--
-- Name: customer_addresses customer_addresses_customer_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customer_addresses
    ADD CONSTRAINT customer_addresses_customer_fk FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: customer_preferences customer_preferences_customer_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.customer_preferences
    ADD CONSTRAINT customer_preferences_customer_fk FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: departments departments_location_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.departments
    ADD CONSTRAINT departments_location_fk FOREIGN KEY (location_id) REFERENCES ecomm.locations(location_id);


--
-- Name: employees employees_department_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.employees
    ADD CONSTRAINT employees_department_fk FOREIGN KEY (department_id) REFERENCES ecomm.departments(department_id);


--
-- Name: employees employees_job_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.employees
    ADD CONSTRAINT employees_job_fk FOREIGN KEY (job_id) REFERENCES ecomm.jobs(job_id);


--
-- Name: employees employees_manager_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.employees
    ADD CONSTRAINT employees_manager_fk FOREIGN KEY (manager_id) REFERENCES ecomm.employees(employee_id);


--
-- Name: inventory fk_inventory_product; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory
    ADD CONSTRAINT fk_inventory_product FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: order_items fk_order_items_order; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.order_items
    ADD CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);


--
-- Name: order_items fk_order_items_product; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.order_items
    ADD CONSTRAINT fk_order_items_product FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: orders fk_orders_customer; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.orders
    ADD CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: payments fk_payments_customer; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payments
    ADD CONSTRAINT fk_payments_customer FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: payments fk_payments_order; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payments
    ADD CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);


--
-- Name: products fk_products_category; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.products
    ADD CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES ecomm.categories(category_id);


--
-- Name: goods_receipts goods_receipts_order_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.goods_receipts
    ADD CONSTRAINT goods_receipts_order_fk FOREIGN KEY (purchase_order_id) REFERENCES ecomm.purchase_orders(purchase_order_id);


--
-- Name: goods_receipts goods_receipts_order_item_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.goods_receipts
    ADD CONSTRAINT goods_receipts_order_item_fk FOREIGN KEY (purchase_order_item_id) REFERENCES ecomm.purchase_order_items(purchase_order_item_id);


--
-- Name: goods_receipts goods_receipts_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.goods_receipts
    ADD CONSTRAINT goods_receipts_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: inventory_audit_log inventory_audit_log_inventory_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory_audit_log
    ADD CONSTRAINT inventory_audit_log_inventory_fk FOREIGN KEY (inventory_id) REFERENCES ecomm.inventory(inventory_id);


--
-- Name: inventory_reservations inventory_reservations_inventory_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory_reservations
    ADD CONSTRAINT inventory_reservations_inventory_fk FOREIGN KEY (inventory_id) REFERENCES ecomm.inventory(inventory_id);


--
-- Name: inventory_reservations inventory_reservations_order_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.inventory_reservations
    ADD CONSTRAINT inventory_reservations_order_fk FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);


--
-- Name: locations locations_country_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.locations
    ADD CONSTRAINT locations_country_fk FOREIGN KEY (country_id) REFERENCES ecomm.countries(country_id);


--
-- Name: loyalty_accounts loyalty_accounts_customer_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_accounts
    ADD CONSTRAINT loyalty_accounts_customer_fk FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: loyalty_transactions loyalty_transactions_account_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_transactions
    ADD CONSTRAINT loyalty_transactions_account_fk FOREIGN KEY (loyalty_account_id) REFERENCES ecomm.loyalty_accounts(loyalty_account_id);


--
-- Name: loyalty_transactions loyalty_transactions_customer_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.loyalty_transactions
    ADD CONSTRAINT loyalty_transactions_customer_fk FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: order_status_history order_status_history_order_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.order_status_history
    ADD CONSTRAINT order_status_history_order_fk FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);


--
-- Name: payment_attempts payment_attempts_payment_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.payment_attempts
    ADD CONSTRAINT payment_attempts_payment_fk FOREIGN KEY (payment_id) REFERENCES ecomm.payments(payment_id);


--
-- Name: price_list_items price_list_items_list_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.price_list_items
    ADD CONSTRAINT price_list_items_list_fk FOREIGN KEY (price_list_id) REFERENCES ecomm.price_lists(price_list_id);


--
-- Name: price_list_items price_list_items_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.price_list_items
    ADD CONSTRAINT price_list_items_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: product_attribute_values product_attribute_values_attribute_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_attribute_values
    ADD CONSTRAINT product_attribute_values_attribute_fk FOREIGN KEY (attribute_id) REFERENCES ecomm.product_attributes(attribute_id);


--
-- Name: product_attribute_values product_attribute_values_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_attribute_values
    ADD CONSTRAINT product_attribute_values_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: product_bundle_items product_bundle_items_bundle_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_bundle_items
    ADD CONSTRAINT product_bundle_items_bundle_fk FOREIGN KEY (bundle_id) REFERENCES ecomm.product_bundles(bundle_id);


--
-- Name: product_bundle_items product_bundle_items_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_bundle_items
    ADD CONSTRAINT product_bundle_items_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: product_images product_images_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.product_images
    ADD CONSTRAINT product_images_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: promotion_rules promotion_rules_promotion_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.promotion_rules
    ADD CONSTRAINT promotion_rules_promotion_fk FOREIGN KEY (promotion_id) REFERENCES ecomm.promotions(promotion_id);


--
-- Name: purchase_order_items purchase_order_items_order_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_order_items
    ADD CONSTRAINT purchase_order_items_order_fk FOREIGN KEY (purchase_order_id) REFERENCES ecomm.purchase_orders(purchase_order_id);


--
-- Name: purchase_order_items purchase_order_items_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_order_items
    ADD CONSTRAINT purchase_order_items_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: purchase_order_items purchase_order_items_supplier_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_order_items
    ADD CONSTRAINT purchase_order_items_supplier_product_fk FOREIGN KEY (supplier_product_id) REFERENCES ecomm.supplier_products(supplier_product_id);


--
-- Name: purchase_orders purchase_orders_supplier_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_orders
    ADD CONSTRAINT purchase_orders_supplier_fk FOREIGN KEY (supplier_id) REFERENCES ecomm.suppliers(supplier_id);


--
-- Name: purchase_orders purchase_orders_warehouse_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.purchase_orders
    ADD CONSTRAINT purchase_orders_warehouse_fk FOREIGN KEY (warehouse_id) REFERENCES ecomm.warehouses(warehouse_id);


--
-- Name: refunds refunds_payment_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.refunds
    ADD CONSTRAINT refunds_payment_fk FOREIGN KEY (payment_id) REFERENCES ecomm.payments(payment_id);


--
-- Name: return_items return_items_order_item_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_items
    ADD CONSTRAINT return_items_order_item_fk FOREIGN KEY (order_item_id) REFERENCES ecomm.order_items(order_item_id);


--
-- Name: return_items return_items_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_items
    ADD CONSTRAINT return_items_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: return_items return_items_request_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_items
    ADD CONSTRAINT return_items_request_fk FOREIGN KEY (return_request_id) REFERENCES ecomm.return_requests(return_request_id);


--
-- Name: return_requests return_requests_customer_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_requests
    ADD CONSTRAINT return_requests_customer_fk FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: return_requests return_requests_order_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.return_requests
    ADD CONSTRAINT return_requests_order_fk FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);


--
-- Name: shipment_items shipment_items_order_item_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipment_items
    ADD CONSTRAINT shipment_items_order_item_fk FOREIGN KEY (order_item_id) REFERENCES ecomm.order_items(order_item_id);


--
-- Name: shipment_items shipment_items_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipment_items
    ADD CONSTRAINT shipment_items_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: shipment_items shipment_items_shipment_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipment_items
    ADD CONSTRAINT shipment_items_shipment_fk FOREIGN KEY (shipment_id) REFERENCES ecomm.shipments(shipment_id);


--
-- Name: shipments shipments_order_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipments
    ADD CONSTRAINT shipments_order_fk FOREIGN KEY (order_id) REFERENCES ecomm.orders(order_id);


--
-- Name: shipments shipments_warehouse_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shipments
    ADD CONSTRAINT shipments_warehouse_fk FOREIGN KEY (warehouse_id) REFERENCES ecomm.warehouses(warehouse_id);


--
-- Name: shopping_carts shopping_carts_customer_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.shopping_carts
    ADD CONSTRAINT shopping_carts_customer_fk FOREIGN KEY (customer_id) REFERENCES ecomm.customers(customer_id);


--
-- Name: stock_movements stock_movements_inventory_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.stock_movements
    ADD CONSTRAINT stock_movements_inventory_fk FOREIGN KEY (inventory_id) REFERENCES ecomm.inventory(inventory_id);


--
-- Name: supplier_products supplier_products_product_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.supplier_products
    ADD CONSTRAINT supplier_products_product_fk FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);


--
-- Name: supplier_products supplier_products_supplier_fk; Type: FK CONSTRAINT; Schema: ecomm; Owner: -
--

ALTER TABLE ONLY ecomm.supplier_products
    ADD CONSTRAINT supplier_products_supplier_fk FOREIGN KEY (supplier_id) REFERENCES ecomm.suppliers(supplier_id);


--
-- PostgreSQL database dump complete
--

\unrestrict 0pOcqifmrsEBcli71go3iMmfvVAgro2QQAkENmySHdFv9PFDesEhfxWjDpPv4UH

