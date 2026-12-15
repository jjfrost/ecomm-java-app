ALTER TABLE "ecomm"."supplier_products"
    ADD CONSTRAINT "supplier_products_supplier_fk" FOREIGN KEY (supplier_id) REFERENCES ecomm.suppliers(supplier_id);
