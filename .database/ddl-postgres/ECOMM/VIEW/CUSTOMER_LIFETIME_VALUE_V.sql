CREATE VIEW "ecomm"."customer_lifetime_value_v" ("customer_id", "customer_name", "email", "order_count", "total_spent", "average_order_value", "first_order_at", "last_order_at", "lifetime_value_tier") AS
 SELECT customer_id,
    customer_name,
    email,
    order_count,
    total_spent,
    average_order_value,
    first_order_at,
    last_order_at,
    lifetime_value_tier
   FROM ecomm.migration_missing_customer_lifetime_value_v() migration_missing_customer_lifetime_value_v(customer_id, customer_name, email, order_count, total_spent, average_order_value, first_order_at, last_order_at, lifetime_value_tier);
