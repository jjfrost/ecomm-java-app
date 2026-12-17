CREATE INDEX price_lists_effective_idx
    ON ECOMM.price_lists (
        is_active,
        priority DESC,
        valid_from,
        valid_to
    ) TABLESPACE USERS;
