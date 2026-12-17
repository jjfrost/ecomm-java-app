CREATE UNIQUE INDEX product_bundles_name_ci_uq
    ON ECOMM.product_bundles (upper(bundle_name)) TABLESPACE USERS;
