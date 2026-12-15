-- Extract artifact: created by constraint purchase_order_items_order_product_key in ECOMM\TABLE\PURCHASE_ORDER_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX purchase_order_items_order_product_key ON ecomm.purchase_order_items USING btree (purchase_order_id, supplier_product_id);
