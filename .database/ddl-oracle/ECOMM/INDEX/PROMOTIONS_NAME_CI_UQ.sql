CREATE UNIQUE INDEX promotions_name_ci_uq
    ON ECOMM.promotions (upper(name)) TABLESPACE USERS;
