CREATE UNIQUE INDEX warehouses_code_ci_uq
    ON ECOMM.warehouses (upper(warehouse_code)) TABLESPACE USERS;
