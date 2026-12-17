CREATE OR REPLACE VIEW ECOMM.employee_directory_v AS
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
  FROM ECOMM.employees e
  JOIN ECOMM.jobs j
    ON j.job_id = e.job_id
  LEFT JOIN ECOMM.departments d
    ON d.department_id = e.department_id
  LEFT JOIN ECOMM.locations l
    ON l.location_id = d.location_id;
