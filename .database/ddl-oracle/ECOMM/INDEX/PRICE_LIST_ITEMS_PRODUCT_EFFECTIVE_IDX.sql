CREATE INDEX price_list_items_product_effective_idx
    ON ECOMM.price_list_items (
        product_id,
        minimum_quantity DESC,
        valid_from,
        valid_to,
        price_list_id
    ) TABLESPACE USERS;
