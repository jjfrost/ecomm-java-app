-- Extract artifact: created by constraint jobs_pkey in ECOMM\TABLE\JOBS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX jobs_pkey ON ecomm.jobs USING btree (job_id);
