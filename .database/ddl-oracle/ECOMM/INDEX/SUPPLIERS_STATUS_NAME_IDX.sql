CREATE INDEX suppliers_status_name_idx
    ON ECOMM.suppliers (supplier_status, upper(supplier_name)) TABLESPACE USERS;
