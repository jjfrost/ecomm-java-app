ALTER TABLE "ecomm"."departments"
    ADD CONSTRAINT "departments_location_fk" FOREIGN KEY (location_id) REFERENCES ecomm.locations(location_id);
