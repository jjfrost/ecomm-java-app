ALTER TABLE "ecomm"."promotion_rules"
    ADD CONSTRAINT "promotion_rules_promotion_fk" FOREIGN KEY (promotion_id) REFERENCES ecomm.promotions(promotion_id);
