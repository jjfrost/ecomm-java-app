CREATE INDEX promotions_effective_idx
    ON ECOMM.promotions (
        is_active,
        priority DESC,
        valid_from,
        valid_to
    ) TABLESPACE USERS;
