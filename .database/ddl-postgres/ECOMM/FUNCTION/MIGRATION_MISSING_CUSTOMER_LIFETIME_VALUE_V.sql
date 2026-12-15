CREATE FUNCTION ecomm.migration_missing_customer_lifetime_value_v()
 RETURNS TABLE(customer_id bigint, customer_name text, email text, order_count bigint, total_spent numeric, average_order_value numeric, first_order_at timestamp with time zone, last_order_at timestamp with time zone, lifetime_value_tier text)
 LANGUAGE plpgsql
AS $function$
BEGIN
	RAISE EXCEPTION
		'Missing Oracle definition for ECOMM.CUSTOMER_LIFETIME_VALUE_V; customer validation is required';
END;
$function$;
