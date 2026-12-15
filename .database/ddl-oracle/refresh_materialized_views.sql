-- Run after loading/changing order data; this complete refresh rebuilds PRODUCT_SALES_MV.
-- Commit the load first; Oracle materialized-view refresh is committing maintenance.
WHENEVER SQLERROR EXIT SQL.SQLCODE
BEGIN
    DBMS_MVIEW.REFRESH(LIST => 'ECOMM.PRODUCT_SALES_MV', METHOD => 'C');
END;
/
