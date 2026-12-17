CREATE INDEX return_items_request_disposition_idx
    ON ECOMM.return_items (
        return_request_id,
        disposition,
        return_item_id
    ) TABLESPACE USERS;
