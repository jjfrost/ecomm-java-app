CREATE INDEX order_status_history_order_changed_idx
    ON ECOMM.order_status_history (order_id, changed_at DESC, history_id DESC) TABLESPACE USERS;
