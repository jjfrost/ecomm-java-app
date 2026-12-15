-- Extract artifact: created by constraint categories_pkey in ECOMM\TABLE\CATEGORIES.sql.
-- Not included separately by install.sql, to avoid duplicate index creation.
CREATE UNIQUE INDEX categories_pkey ON ecomm.categories USING btree (category_id);
