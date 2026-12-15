ALTER TABLE "ecomm"."cart_items"
    ADD CONSTRAINT "cart_items_cart_fk" FOREIGN KEY (cart_id) REFERENCES ecomm.shopping_carts(cart_id);
