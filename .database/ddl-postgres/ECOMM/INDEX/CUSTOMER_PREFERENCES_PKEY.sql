-- Extract artifact: created by constraint customer_preferences_pkey in ECOMM\TABLE\CUSTOMER_PREFERENCES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX customer_preferences_pkey ON ecomm.customer_preferences USING btree (preference_id);
