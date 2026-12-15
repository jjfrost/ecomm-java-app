-- Extract artifact: created by constraint return_requests_pkey in ECOMM\TABLE\RETURN_REQUESTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX return_requests_pkey ON ecomm.return_requests USING btree (return_request_id);
