CREATE UNIQUE INDEX coupons_code_ci_uq
    ON ECOMM.coupons (upper(code)) TABLESPACE USERS;
