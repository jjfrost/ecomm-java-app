CREATE VIEW "ecomm"."employee_directory_v" ("employee_id", "first_name", "last_name", "email", "phone_number", "hire_date", "job_id", "job_title", "manager_id", "department_id", "department_name", "location_id", "city", "state_province", "country_id") AS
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
