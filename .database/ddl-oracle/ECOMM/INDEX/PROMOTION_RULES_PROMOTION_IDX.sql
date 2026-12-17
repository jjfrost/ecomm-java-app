CREATE INDEX promotion_rules_promotion_idx
    ON ECOMM.promotion_rules (promotion_id, promotion_rule_id) TABLESPACE USERS;
