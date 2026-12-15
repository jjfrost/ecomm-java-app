CREATE FUNCTION ecomm.promote_employee(p_employee_id bigint, p_raise_pct double precision, p_new_job_id character varying, p_effective_date timestamp without time zone, p_bonus_amount numeric, p_justification text, p_approved_by integer, p_review_ts timestamp with time zone, p_priority_score real)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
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
$function$;
