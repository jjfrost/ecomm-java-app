CREATE FUNCTION ecomm.migration_missing_product_sales_mv()
 RETURNS TABLE(product_id bigint, product_name text, category_id bigint, units_sold bigint, order_count bigint, gross_revenue numeric, net_revenue numeric, average_unit_price numeric, last_sold_at timestamp with time zone)
 LANGUAGE plpgsql
AS $function$
BEGIN
	RAISE EXCEPTION
		'Missing Oracle definition for ECOMM.PRODUCT_SALES_MV; customer validation is required';
END;
$function$;
