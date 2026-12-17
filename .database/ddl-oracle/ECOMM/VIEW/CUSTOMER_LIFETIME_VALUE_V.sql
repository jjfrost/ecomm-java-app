CREATE OR REPLACE VIEW ECOMM.customer_lifetime_value_v AS
SELECT c.customer_id,
       c.name AS customer_name,
       c.email,
       COUNT(CASE WHEN o.status <> 'CANCELLED' THEN o.order_id END) AS order_count,
       NVL(SUM(CASE WHEN o.status <> 'CANCELLED' THEN o.total_amount ELSE 0 END), 0)
           AS total_spent,
       NVL(AVG(CASE WHEN o.status <> 'CANCELLED' THEN o.total_amount END), 0)
           AS average_order_value,
       MIN(CASE WHEN o.status <> 'CANCELLED' THEN o.order_date END) AS first_order_at,
       MAX(CASE WHEN o.status <> 'CANCELLED' THEN o.order_date END) AS last_order_at,
       CASE
           WHEN NVL(SUM(CASE WHEN o.status <> 'CANCELLED'
                             THEN o.total_amount ELSE 0 END), 0) >= 10000
               THEN 'PLATINUM'
           WHEN NVL(SUM(CASE WHEN o.status <> 'CANCELLED'
                             THEN o.total_amount ELSE 0 END), 0) >= 5000
               THEN 'GOLD'
           WHEN NVL(SUM(CASE WHEN o.status <> 'CANCELLED'
                             THEN o.total_amount ELSE 0 END), 0) >= 1000
               THEN 'SILVER'
           ELSE 'BRONZE'
       END AS lifetime_value_tier
  FROM ECOMM.customers c
  LEFT JOIN ECOMM.orders o
    ON o.customer_id = c.customer_id
 GROUP BY c.customer_id, c.name, c.email;
