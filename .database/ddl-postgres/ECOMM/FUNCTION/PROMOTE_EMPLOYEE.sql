CREATE FUNCTION ecomm.promote_employee(p_employee_id bigint, p_raise_pct numeric)
 RETURNS numeric
 LANGUAGE plpgsql
AS $function$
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
$function$;
