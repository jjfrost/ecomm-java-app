CREATE TABLE ECOMM.promotions (
    promotion_id NUMBER(19) NOT NULL,
    name VARCHAR2(100 CHAR) NOT NULL,
    description VARCHAR2(500 CHAR),
    discount_type VARCHAR2(30 CHAR) NOT NULL,
    discount_value NUMBER(12,2) NOT NULL,
    valid_from TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    valid_to TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    is_active CHAR(1) NOT NULL,
    priority NUMBER(10) NOT NULL,
    usage_limit NUMBER(19),
    usage_count NUMBER(19) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT promotions_pkey PRIMARY KEY (promotion_id),
    CONSTRAINT promotions_name_key UNIQUE (name),
    CONSTRAINT promotions_discount_type_check CHECK (
        discount_type IN ('PERCENTAGE', 'FIXED_AMOUNT')
    ),
    CONSTRAINT promotions_discount_value_check CHECK (
        discount_value >= 0
        AND (discount_type <> 'PERCENTAGE' OR discount_value <= 100)
    ),
    CONSTRAINT promotions_active_check CHECK (is_active IN ('Y', 'N')),
    CONSTRAINT promotions_window_check CHECK (valid_to > valid_from),
    CONSTRAINT promotions_usage_check CHECK (
        usage_count >= 0
        AND (usage_limit IS NULL OR usage_limit >= usage_count)
    )
) TABLESPACE USERS;
