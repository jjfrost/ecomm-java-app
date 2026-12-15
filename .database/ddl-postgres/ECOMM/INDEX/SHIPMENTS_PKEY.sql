-- Extract artifact: created by constraint shipments_pkey in ECOMM\TABLE\SHIPMENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX shipments_pkey ON ecomm.shipments USING btree (shipment_id);
