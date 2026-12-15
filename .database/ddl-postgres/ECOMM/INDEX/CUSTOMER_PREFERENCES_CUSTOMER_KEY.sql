-- Extract artifact: created by constraint customer_preferences_customer_key in ECOMM\TABLE\CUSTOMER_PREFERENCES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX customer_preferences_customer_key ON ecomm.customer_preferences USING btree (customer_id, preference_key);
