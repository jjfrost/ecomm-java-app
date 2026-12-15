ALTER TABLE "ecomm"."coupons"
    ADD CONSTRAINT "coupons_promotion_fk" FOREIGN KEY (promotion_id) REFERENCES ecomm.promotions(promotion_id);
