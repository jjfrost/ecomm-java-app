CREATE UNIQUE INDEX suppliers_email_ci_uq
    ON ECOMM.suppliers (upper(contact_email)) TABLESPACE USERS;
