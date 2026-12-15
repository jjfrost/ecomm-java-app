ALTER TABLE "ecomm"."countries"
    ADD CONSTRAINT "countries_region_fk" FOREIGN KEY (region_id) REFERENCES ecomm.regions(region_id);
