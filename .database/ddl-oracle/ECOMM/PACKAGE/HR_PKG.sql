CREATE OR REPLACE PACKAGE ECOMM.hr_pkg AS
    PROCEDURE promote_employee(p_emp_id IN NUMBER, p_raise_pct IN NUMBER);
    PROCEDURE assign_manager(p_emp_id IN NUMBER, p_mgr_id IN NUMBER);
END hr_pkg;
/
