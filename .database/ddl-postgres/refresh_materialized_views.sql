-- No materialized views existed in ecomm at export time.
-- ecomm.product_sales_mv is an ordinary view and must not be refreshed.
\set ON_ERROR_STOP on
\echo No materialized views were exported; nothing to refresh.
