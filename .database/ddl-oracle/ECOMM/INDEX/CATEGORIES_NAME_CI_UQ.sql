CREATE UNIQUE INDEX categories_name_ci_uq
    ON ECOMM.categories (UPPER(category_name)) TABLESPACE USERS;
