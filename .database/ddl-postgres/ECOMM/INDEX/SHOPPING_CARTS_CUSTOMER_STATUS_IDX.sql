CREATE INDEX shopping_carts_customer_status_idx ON ecomm.shopping_carts USING btree (customer_id, status);
