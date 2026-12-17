CREATE UNIQUE INDEX suppliers_code_ci_uq
    ON ECOMM.suppliers (upper(supplier_code)) TABLESPACE USERS;
