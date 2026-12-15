ALTER TABLE "ecomm"."goods_receipts"
    ADD CONSTRAINT "goods_receipts_order_item_fk" FOREIGN KEY (purchase_order_item_id) REFERENCES ecomm.purchase_order_items(purchase_order_item_id);
