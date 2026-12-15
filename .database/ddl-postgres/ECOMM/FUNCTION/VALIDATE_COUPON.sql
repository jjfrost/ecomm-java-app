CREATE FUNCTION ecomm.validate_coupon(p_coupon_code text, p_customer_id bigint, p_subtotal numeric, p_as_of timestamp with time zone)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
BEGIN
	RAISE EXCEPTION
		'Missing Oracle body for ECOMM.PRICING_PKG.VALIDATE_COUPON; customer validation is required';
END;
$function$;
