-- Extract artifact: created by constraint departments_pkey in ECOMM\TABLE\DEPARTMENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX departments_pkey ON ecomm.departments USING btree (department_id);
