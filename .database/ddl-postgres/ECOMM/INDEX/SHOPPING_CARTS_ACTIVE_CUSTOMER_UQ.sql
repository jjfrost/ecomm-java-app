CREATE UNIQUE INDEX shopping_carts_active_customer_uq ON ecomm.shopping_carts USING btree (customer_id) WHERE ((status)::text = 'ACTIVE'::text);
