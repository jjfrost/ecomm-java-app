CREATE MATERIALIZED VIEW ECOMM.product_sales_mv
BUILD IMMEDIATE
REFRESH COMPLETE ON DEMAND
AS
SELECT p.product_id,
       p.name AS product_name,
       p.category_id,
       CAST(NVL(SUM(CASE WHEN o.status <> 'CANCELLED'
                         THEN oi.quantity ELSE 0 END), 0) AS NUMBER(19)) AS units_sold,
       COUNT(DISTINCT CASE WHEN o.status <> 'CANCELLED' THEN o.order_id END)
           AS order_count,
       NVL(SUM(CASE WHEN o.status <> 'CANCELLED'
                    THEN oi.quantity * oi.unit_price ELSE 0 END), 0) AS gross_revenue,
       NVL(SUM(CASE WHEN o.status <> 'CANCELLED'
                    THEN oi.quantity * oi.unit_price ELSE 0 END), 0) AS net_revenue,
       NVL(AVG(CASE WHEN o.status <> 'CANCELLED' THEN oi.unit_price END), 0)
           AS average_unit_price,
       MAX(CASE WHEN o.status <> 'CANCELLED' THEN o.order_date END) AS last_sold_at
  FROM ECOMM.products p
  LEFT JOIN ECOMM.order_items oi
    ON oi.product_id = p.product_id
  LEFT JOIN ECOMM.orders o
    ON o.order_id = oi.order_id
 GROUP BY p.product_id, p.name, p.category_id;
