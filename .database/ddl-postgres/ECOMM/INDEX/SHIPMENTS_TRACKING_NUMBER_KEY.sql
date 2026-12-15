-- Extract artifact: created by constraint shipments_tracking_number_key in ECOMM\TABLE\SHIPMENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX shipments_tracking_number_key ON ecomm.shipments USING btree (tracking_number);
