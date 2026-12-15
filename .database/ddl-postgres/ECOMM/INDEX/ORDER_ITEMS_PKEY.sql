-- Extract artifact: created by constraint order_items_pkey in ECOMM\TABLE\ORDER_ITEMS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX order_items_pkey ON ecomm.order_items USING btree (order_item_id);
