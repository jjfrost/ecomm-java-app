-- Extract artifact: created by constraint orders_pkey in ECOMM\TABLE\ORDERS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX orders_pkey ON ecomm.orders USING btree (order_id);
