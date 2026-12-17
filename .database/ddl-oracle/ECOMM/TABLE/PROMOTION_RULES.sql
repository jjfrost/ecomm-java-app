CREATE TABLE ECOMM.promotion_rules (
    promotion_rule_id NUMBER(19) NOT NULL,
    promotion_id NUMBER(19) NOT NULL,
    rule_type VARCHAR2(30 CHAR) NOT NULL,
    rule_operator VARCHAR2(30 CHAR) NOT NULL,
    rule_value VARCHAR2(500 CHAR) NOT NULL,
    created_at TIMESTAMP(6) WITH TIME ZONE NOT NULL,
    CONSTRAINT promotion_rules_pkey PRIMARY KEY (promotion_rule_id),
    CONSTRAINT promotion_rules_promotion_fk
        FOREIGN KEY (promotion_id)
        REFERENCES ECOMM.promotions(promotion_id),
    CONSTRAINT promotion_rules_type_check CHECK (
        rule_type IN (
            'MINIMUM_SUBTOTAL',
            'MINIMUM_QUANTITY',
            'PRODUCT',
            'CUSTOMER_SEGMENT',
            'FIRST_ORDER'
        )
    ),
    CONSTRAINT promotion_rules_operator_check CHECK (
        rule_operator IN (
            'EQUALS',
            'NOT_EQUALS',
            'GREATER_THAN',
            'GREATER_THAN_OR_EQUAL',
            'LESS_THAN',
            'IN'
        )
    )
) TABLESPACE USERS;
