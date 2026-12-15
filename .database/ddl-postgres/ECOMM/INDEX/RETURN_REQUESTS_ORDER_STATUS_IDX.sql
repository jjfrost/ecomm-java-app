CREATE INDEX return_requests_order_status_idx ON ecomm.return_requests USING btree (order_id, return_status);
