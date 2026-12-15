CREATE TABLE "ecomm"."promotion_rules" (
    "promotion_rule_id" bigint NOT NULL,
    "promotion_id" bigint NOT NULL,
    "rule_type" character varying(30) NOT NULL,
    "rule_operator" character varying(30) NOT NULL,
    "rule_value" character varying(500) NOT NULL,
    "created_at" timestamp with time zone NOT NULL
) USING heap;

ALTER TABLE "ecomm"."promotion_rules"
    ADD CONSTRAINT "promotion_rules_operator_check" CHECK (((rule_operator)::text = ANY ((ARRAY['EQUALS'::character varying, 'NOT_EQUALS'::character varying, 'GREATER_THAN'::character varying, 'GREATER_THAN_OR_EQUAL'::character varying, 'LESS_THAN'::character varying, 'IN'::character varying])::text[])));

ALTER TABLE "ecomm"."promotion_rules"
    ADD CONSTRAINT "promotion_rules_type_check" CHECK (((rule_type)::text = ANY ((ARRAY['MINIMUM_SUBTOTAL'::character varying, 'MINIMUM_QUANTITY'::character varying, 'PRODUCT'::character varying, 'CUSTOMER_SEGMENT'::character varying, 'FIRST_ORDER'::character varying])::text[])));

ALTER TABLE "ecomm"."promotion_rules"
    ADD CONSTRAINT "promotion_rules_pkey" PRIMARY KEY (promotion_rule_id);
