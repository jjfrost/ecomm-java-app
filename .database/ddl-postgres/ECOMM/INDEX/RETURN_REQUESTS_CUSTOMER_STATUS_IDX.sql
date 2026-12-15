CREATE INDEX return_requests_customer_status_idx ON ecomm.return_requests USING btree (customer_id, return_status);
