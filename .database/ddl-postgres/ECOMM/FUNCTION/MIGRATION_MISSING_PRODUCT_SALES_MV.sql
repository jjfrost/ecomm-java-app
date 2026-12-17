CREATE FUNCTION ecomm.migration_missing_product_sales_mv()
 RETURNS TABLE(product_id bigint, product_name text, category_id bigint, units_sold bigint, order_count bigint, gross_revenue numeric, net_revenue numeric, average_unit_price numeric, last_sold_at timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
    SELECT v.product_id, v.product_name, v.category_id, v.units_sold, v.order_count,
           v.gross_revenue, v.net_revenue, v.average_unit_price, v.last_sold_at
      FROM ecomm.product_sales_mv v
$function$;
