ALTER TABLE "ecomm"."purchase_order_items"
    ADD CONSTRAINT "purchase_order_items_order_fk" FOREIGN KEY (purchase_order_id) REFERENCES ecomm.purchase_orders(purchase_order_id);
