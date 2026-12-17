CREATE UNIQUE INDEX customers_email_ci_uq
    ON ECOMM.customers (UPPER(email)) TABLESPACE USERS;
