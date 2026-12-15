-- Extract artifact: created by constraint promotion_rules_pkey in ECOMM\TABLE\PROMOTION_RULES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX promotion_rules_pkey ON ecomm.promotion_rules USING btree (promotion_rule_id);
