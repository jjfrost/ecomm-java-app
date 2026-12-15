CREATE INDEX refunds_payment_status_idx ON ecomm.refunds USING btree (payment_id, refund_status);
