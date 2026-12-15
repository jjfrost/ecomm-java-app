CREATE TABLE "ecomm"."employees" (
    "employee_id" bigint NOT NULL,
    "first_name" character varying(20),
    "last_name" character varying(25) NOT NULL,
    "email" character varying(25) NOT NULL,
    "phone_number" character varying(20),
    "hire_date" date NOT NULL,
    "job_id" character varying(10) NOT NULL,
    "salary" numeric(8,2),
    "commission_pct" numeric(2,2),
    "manager_id" bigint,
    "department_id" bigint
) USING heap;

ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_commission_check" CHECK (((commission_pct IS NULL) OR ((commission_pct >= (0)::numeric) AND (commission_pct <= 0.99))));

ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_salary_check" CHECK (((salary IS NULL) OR (salary >= (0)::numeric)));

ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_pkey" PRIMARY KEY (employee_id);

ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_email_key" UNIQUE (email);
