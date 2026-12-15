ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_department_fk" FOREIGN KEY (department_id) REFERENCES ecomm.departments(department_id);
