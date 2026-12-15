ALTER TABLE "ecomm"."goods_receipts"
    ADD CONSTRAINT "goods_receipts_order_fk" FOREIGN KEY (purchase_order_id) REFERENCES ecomm.purchase_orders(purchase_order_id);
