-- Extract artifact: created by constraint employees_pkey in ECOMM\TABLE\EMPLOYEES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX employees_pkey ON ecomm.employees USING btree (employee_id);
