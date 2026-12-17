CREATE UNIQUE INDEX shopping_carts_active_customer_uq
    ON ECOMM.shopping_carts (
        CASE WHEN status = 'ACTIVE' THEN customer_id END
    ) TABLESPACE USERS;
