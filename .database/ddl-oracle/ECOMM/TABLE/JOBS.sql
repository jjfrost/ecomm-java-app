CREATE TABLE ECOMM.jobs (
    job_id VARCHAR2(10 CHAR) NOT NULL,
    job_title VARCHAR2(100 CHAR) NOT NULL,
    min_salary NUMBER(10,2),
    max_salary NUMBER(10,2),
    CONSTRAINT jobs_pkey PRIMARY KEY (job_id),
    CONSTRAINT jobs_salary_range_check CHECK (
        min_salary IS NULL
        OR max_salary IS NULL
        OR min_salary <= max_salary
    )
) TABLESPACE USERS;
