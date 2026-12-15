ALTER TABLE "ecomm"."employees"
    ADD CONSTRAINT "employees_job_fk" FOREIGN KEY (job_id) REFERENCES ecomm.jobs(job_id);
