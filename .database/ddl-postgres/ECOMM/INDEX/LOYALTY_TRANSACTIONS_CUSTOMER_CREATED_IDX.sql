CREATE INDEX loyalty_transactions_customer_created_idx ON ecomm.loyalty_transactions USING btree (customer_id, created_at DESC, loyalty_transaction_id DESC);
