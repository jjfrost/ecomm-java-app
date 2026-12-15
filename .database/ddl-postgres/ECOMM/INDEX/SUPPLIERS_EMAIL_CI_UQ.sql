CREATE UNIQUE INDEX suppliers_email_ci_uq ON ecomm.suppliers USING btree (upper((contact_email)::text));
