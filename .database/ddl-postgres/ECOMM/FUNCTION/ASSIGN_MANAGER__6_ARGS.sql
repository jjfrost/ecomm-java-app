CREATE FUNCTION ecomm.assign_manager(p_employee_id bigint, p_manager_id bigint, p_effective_date timestamp without time zone, p_notes character varying, p_force_flag character, p_correlation_id bytea)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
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
$function$;
