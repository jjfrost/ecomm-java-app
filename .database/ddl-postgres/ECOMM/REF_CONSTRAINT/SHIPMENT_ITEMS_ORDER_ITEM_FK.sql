ALTER TABLE "ecomm"."shipment_items"
    ADD CONSTRAINT "shipment_items_order_item_fk" FOREIGN KEY (order_item_id) REFERENCES ecomm.order_items(order_item_id);
