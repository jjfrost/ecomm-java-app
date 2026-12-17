CREATE INDEX product_bundle_items_bundle_order_idx
    ON ECOMM.product_bundle_items (bundle_id, bundle_item_id) TABLESPACE USERS;
