CREATE OR REPLACE PACKAGE BODY ECOMM.hr_pkg AS
    PROCEDURE promote_employee(p_emp_id IN NUMBER, p_raise_pct IN NUMBER) IS
    BEGIN
        IF p_raise_pct IS NULL OR p_raise_pct <= 0 OR p_raise_pct > 100 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Raise percentage must be between 0 and 100');
        END IF;

        UPDATE employees
           SET salary = salary + (salary * p_raise_pct / 100)
         WHERE employee_id = p_emp_id;

        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20002, 'Employee was not found');
        END IF;
    END promote_employee;

    PROCEDURE assign_manager(p_emp_id IN NUMBER, p_mgr_id IN NUMBER) IS
        v_count NUMBER;
    BEGIN
        IF p_emp_id = p_mgr_id THEN
            RAISE_APPLICATION_ERROR(-20003, 'An employee cannot manage themselves');
        END IF;

        SELECT COUNT(*) INTO v_count
          FROM employees
         WHERE employee_id = p_emp_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20004, 'Employee was not found');
        END IF;

        IF p_mgr_id IS NOT NULL THEN
            SELECT COUNT(*) INTO v_count
              FROM employees
             WHERE employee_id = p_mgr_id;
            IF v_count = 0 THEN
                RAISE_APPLICATION_ERROR(-20005, 'Manager was not found');
            END IF;
        END IF;

        UPDATE employees
           SET manager_id = p_mgr_id
         WHERE employee_id = p_emp_id;
    END assign_manager;
END hr_pkg;
/
