CREATE INDEX return_items_request_disposition_idx ON ecomm.return_items USING btree (return_request_id, disposition, return_item_id);
