CREATE UNIQUE INDEX customer_addresses_default_uq
    ON ECOMM.customer_addresses (
        CASE WHEN is_default = 'Y' THEN customer_id END
    ) TABLESPACE USERS;
