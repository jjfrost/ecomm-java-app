CREATE TABLE ECOMM.employees (
    employee_id NUMBER(19) NOT NULL,
    first_name VARCHAR2(20 CHAR),
    last_name VARCHAR2(25 CHAR) NOT NULL,
    email VARCHAR2(25 CHAR) NOT NULL,
    phone_number VARCHAR2(20 CHAR),
    hire_date date NOT NULL,
    job_id VARCHAR2(10 CHAR) NOT NULL,
    salary NUMBER(8,2),
    commission_pct NUMBER(2,2),
    manager_id NUMBER(19),
    department_id NUMBER(19),
    CONSTRAINT employees_pkey PRIMARY KEY (employee_id),
    CONSTRAINT employees_email_key UNIQUE (email),
    CONSTRAINT employees_job_fk
        FOREIGN KEY (job_id)
        REFERENCES ECOMM.jobs(job_id),
    CONSTRAINT employees_manager_fk
        FOREIGN KEY (manager_id)
        REFERENCES ECOMM.employees(employee_id),
    CONSTRAINT employees_department_fk
        FOREIGN KEY (department_id)
        REFERENCES ECOMM.departments(department_id),
    CONSTRAINT employees_salary_check CHECK (salary IS NULL OR salary >= 0),
    CONSTRAINT employees_commission_check CHECK (
        commission_pct IS NULL
        OR commission_pct BETWEEN 0 AND 0.99
    )
) TABLESPACE USERS;
