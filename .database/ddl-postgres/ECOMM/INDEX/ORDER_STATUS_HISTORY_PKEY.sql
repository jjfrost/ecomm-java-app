-- Extract artifact: created by constraint order_status_history_pkey in ECOMM\TABLE\ORDER_STATUS_HISTORY.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX order_status_history_pkey ON ecomm.order_status_history USING btree (history_id);
