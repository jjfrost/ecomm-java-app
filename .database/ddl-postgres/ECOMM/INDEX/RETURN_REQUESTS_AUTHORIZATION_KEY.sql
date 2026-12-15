-- Extract artifact: created by constraint return_requests_authorization_key in ECOMM\TABLE\RETURN_REQUESTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX return_requests_authorization_key ON ecomm.return_requests USING btree (authorization_code);
