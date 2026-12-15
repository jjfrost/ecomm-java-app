ALTER TABLE "ecomm"."purchase_orders"
    ADD CONSTRAINT "purchase_orders_supplier_fk" FOREIGN KEY (supplier_id) REFERENCES ecomm.suppliers(supplier_id);
