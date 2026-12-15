ALTER TABLE "ecomm"."stock_movements"
    ADD CONSTRAINT "stock_movements_inventory_fk" FOREIGN KEY (inventory_id) REFERENCES ecomm.inventory(inventory_id);
