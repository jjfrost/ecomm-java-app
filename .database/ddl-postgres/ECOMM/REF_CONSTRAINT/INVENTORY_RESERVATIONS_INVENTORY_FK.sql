ALTER TABLE "ecomm"."inventory_reservations"
    ADD CONSTRAINT "inventory_reservations_inventory_fk" FOREIGN KEY (inventory_id) REFERENCES ecomm.inventory(inventory_id);
