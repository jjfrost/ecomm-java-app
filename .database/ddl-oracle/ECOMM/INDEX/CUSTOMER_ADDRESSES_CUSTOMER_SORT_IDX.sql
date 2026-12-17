CREATE INDEX customer_addresses_customer_sort_idx
    ON ECOMM.customer_addresses (
        customer_id,
        is_default DESC,
        created_at,
        address_id
    ) TABLESPACE USERS;
