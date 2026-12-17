CREATE TABLE ECOMM.coupons (
    coupon_id NUMBER(19) NOT NULL,
    code VARCHAR2(50 CHAR) NOT NULL,
    promotion_id NUMBER(19) NOT NULL,
    valid_from TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    valid_to TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    usage_limit NUMBER(19),
    usage_count NUMBER(19) NOT NULL,
    per_customer_limit NUMBER(10),
    is_active CHAR(1) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT coupons_pkey PRIMARY KEY (coupon_id),
    CONSTRAINT coupons_code_key UNIQUE (code),
    CONSTRAINT coupons_promotion_fk
        FOREIGN KEY (promotion_id)
        REFERENCES ECOMM.promotions(promotion_id),
    CONSTRAINT coupons_window_check CHECK (valid_to > valid_from),
    CONSTRAINT coupons_usage_check CHECK (
        usage_count >= 0
        AND (usage_limit IS NULL OR usage_limit >= usage_count)
        AND (per_customer_limit IS NULL OR per_customer_limit > 0)
    ),
    CONSTRAINT coupons_active_check CHECK (is_active IN ('Y', 'N'))
) TABLESPACE USERS;
