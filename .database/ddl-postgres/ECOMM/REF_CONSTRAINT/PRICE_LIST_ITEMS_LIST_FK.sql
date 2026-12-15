ALTER TABLE "ecomm"."price_list_items"
    ADD CONSTRAINT "price_list_items_list_fk" FOREIGN KEY (price_list_id) REFERENCES ecomm.price_lists(price_list_id);
