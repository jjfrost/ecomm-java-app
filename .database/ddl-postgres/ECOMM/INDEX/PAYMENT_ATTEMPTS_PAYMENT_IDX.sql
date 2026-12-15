CREATE INDEX payment_attempts_payment_idx ON ecomm.payment_attempts USING btree (payment_id, attempt_number);
