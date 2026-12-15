-- Extract artifact: created by constraint employees_email_key in ECOMM\TABLE\EMPLOYEES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX employees_email_key ON ecomm.employees USING btree (email);
