-- Extract artifact: created by constraint fraud_review_queue_pkey in ECOMM\TABLE\FRAUD_REVIEW_QUEUE.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX fraud_review_queue_pkey ON ecomm.fraud_review_queue USING btree (fraud_review_id);
