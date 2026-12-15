ALTER TABLE "ecomm"."product_attribute_values"
    ADD CONSTRAINT "product_attribute_values_attribute_fk" FOREIGN KEY (attribute_id) REFERENCES ecomm.product_attributes(attribute_id);
