CREATE FUNCTION ecomm.migration_missing_customer_lifetime_value_v()
 RETURNS TABLE(customer_id bigint, customer_name text, email text, order_count bigint, total_spent numeric, average_order_value numeric, first_order_at timestamp with time zone, last_order_at timestamp with time zone, lifetime_value_tier text)
 LANGUAGE sql
 STABLE
AS $function$
    SELECT v.customer_id, v.customer_name, v.email, v.order_count, v.total_spent,
           v.average_order_value, v.first_order_at, v.last_order_at, v.lifetime_value_tier
      FROM ecomm.customer_lifetime_value_v v
$function$;
