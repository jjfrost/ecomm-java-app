ALTER TABLE "ecomm"."locations"
    ADD CONSTRAINT "locations_country_fk" FOREIGN KEY (country_id) REFERENCES ecomm.countries(country_id);
