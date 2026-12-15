-- Extract artifact: created by constraint carrier_events_pkey in ECOMM\TABLE\CARRIER_EVENTS.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX carrier_events_pkey ON ecomm.carrier_events USING btree (carrier_event_id);
