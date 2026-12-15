ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_manager_fk" FOREIGN KEY (manager_id) REFERENCES ecomm.employees(employee_id);
