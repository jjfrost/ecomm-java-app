-- Extract artifact: created by constraint purchase_orders_number_key in ECOMM\TABLE\PURCHASE_ORDERS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX purchase_orders_number_key ON ecomm.purchase_orders USING btree (po_number);
