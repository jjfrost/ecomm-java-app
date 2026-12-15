CREATE FUNCTION ecomm.assign_manager(p_employee_id bigint, p_manager_id bigint)
 RETURNS bigint
 LANGUAGE plpgsql
AS $function$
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
$function$;
