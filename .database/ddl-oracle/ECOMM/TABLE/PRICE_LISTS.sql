CREATE TABLE ECOMM.price_lists (
    price_list_id NUMBER(19) NOT NULL,
    name VARCHAR2(100 CHAR) NOT NULL,
    currency_code VARCHAR2(3 CHAR) NOT NULL,
    valid_from TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    valid_to TIMESTAMP(6) WITH TIME ZONE,
    is_active CHAR(1) NOT NULL,
    priority NUMBER(10) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT price_lists_pkey PRIMARY KEY (price_list_id),
    CONSTRAINT price_lists_name_key UNIQUE (name),
    CONSTRAINT price_lists_active_check CHECK (is_active IN ('Y', 'N')),
    CONSTRAINT price_lists_window_check CHECK (
        valid_to IS NULL OR valid_to > valid_from
    )
) TABLESPACE USERS;
