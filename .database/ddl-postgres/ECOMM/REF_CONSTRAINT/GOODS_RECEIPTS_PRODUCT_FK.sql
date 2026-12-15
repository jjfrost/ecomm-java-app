ALTER TABLE "ecomm"."goods_receipts"
    ADD CONSTRAINT "goods_receipts_product_fk" FOREIGN KEY (product_id) REFERENCES ecomm.products(product_id);
