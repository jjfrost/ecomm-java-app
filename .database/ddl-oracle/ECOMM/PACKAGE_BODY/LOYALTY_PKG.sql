CREATE OR REPLACE PACKAGE BODY ECOMM.loyalty_pkg AS
    FUNCTION calculate_tier(p_points_balance IN NUMBER) RETURN VARCHAR2 DETERMINISTIC IS
        v_points NUMBER := NVL(p_points_balance, 0);
    BEGIN
        RETURN CASE
            WHEN v_points >= 10000 THEN 'PLATINUM'
            WHEN v_points >= 5000 THEN 'GOLD'
            WHEN v_points >= 1000 THEN 'SILVER'
            ELSE 'BRONZE'
        END;
    END calculate_tier;
END loyalty_pkg;
/
