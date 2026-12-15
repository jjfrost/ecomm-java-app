ALTER TABLE "ecomm"."return_items"
    ADD CONSTRAINT "return_items_request_fk" FOREIGN KEY (return_request_id) REFERENCES ecomm.return_requests(return_request_id);
