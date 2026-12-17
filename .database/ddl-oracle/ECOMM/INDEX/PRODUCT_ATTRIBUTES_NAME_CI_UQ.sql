CREATE UNIQUE INDEX product_attributes_name_ci_uq
    ON ECOMM.product_attributes (upper(attribute_name)) TABLESPACE USERS;
