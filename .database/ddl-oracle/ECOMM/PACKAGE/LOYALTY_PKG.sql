CREATE OR REPLACE PACKAGE ECOMM.loyalty_pkg AS
    FUNCTION calculate_tier(p_points_balance IN NUMBER) RETURN VARCHAR2 DETERMINISTIC;
END loyalty_pkg;
/
