CREATE FUNCTION ecomm.calculate_tier(p_points_balance bigint)
 RETURNS text
 LANGUAGE plpgsql
AS $function$
BEGIN
	RAISE EXCEPTION
		'Missing Oracle body for ECOMM.LOYALTY_PKG.CALCULATE_TIER; customer validation is required';
END;
$function$;
