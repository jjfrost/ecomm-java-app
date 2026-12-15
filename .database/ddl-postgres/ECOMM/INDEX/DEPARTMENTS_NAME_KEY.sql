-- Extract artifact: created by constraint departments_name_key in ECOMM\TABLE\DEPARTMENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX departments_name_key ON ecomm.departments USING btree (department_name);
