CREATE FUNCTION ecomm.calculate_tier(p_points_balance bigint)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
BEGIN
    IF p_points_balance < 0 THEN
        -- Oracle raised ORA-20520 through RAISE_APPLICATION_ERROR.
        RAISE EXCEPTION 'Points balance must be nonnegative'
            USING ERRCODE = 'P0001', HINT = 'ORA-20520';
    END IF;
    RETURN CASE
        WHEN p_points_balance >= 10000 THEN 'PLATINUM'
        WHEN p_points_balance >= 5000 THEN 'GOLD'
        WHEN p_points_balance >= 1000 THEN 'SILVER'
        ELSE 'BRONZE'
    END;
END;
$function$;
