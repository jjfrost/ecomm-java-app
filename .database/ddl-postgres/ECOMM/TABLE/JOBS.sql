CREATE TABLE "ecomm"."jobs" (
    "job_id" character varying(10) NOT NULL,
    "job_title" character varying(100) NOT NULL,
    "min_salary" numeric(10,2),
    "max_salary" numeric(10,2)
) USING heap;

ALTER TABLE "ecomm"."jobs"
    ADD CONSTRAINT "jobs_salary_range_check" CHECK (((min_salary IS NULL) OR (max_salary IS NULL) OR (min_salary <= max_salary)));

ALTER TABLE "ecomm"."jobs"
    ADD CONSTRAINT "jobs_pkey" PRIMARY KEY (job_id);
