CREATE VIEW "ecomm"."customer_lifetime_value_v" ("customer_id", "customer_name", "email", "order_count", "total_spent", "average_order_value", "first_order_at", "last_order_at", "lifetime_value_tier") AS
 SELECT c.customer_id,
    (c.name)::text AS customer_name,
    (c.email)::text AS email,
    count(o.order_id) AS order_count,
    COALESCE(sum(o.total_amount), (0)::numeric) AS total_spent,
    COALESCE(avg(o.total_amount), (0)::numeric) AS average_order_value,
    (min(o.order_date))::timestamp with time zone AS first_order_at,
    (max(o.order_date))::timestamp with time zone AS last_order_at,
        CASE
            WHEN (COALESCE(sum(o.total_amount), (0)::numeric) >= (10000)::numeric) THEN 'PLATINUM'::text
            WHEN (COALESCE(sum(o.total_amount), (0)::numeric) >= (5000)::numeric) THEN 'GOLD'::text
            WHEN (COALESCE(sum(o.total_amount), (0)::numeric) >= (1000)::numeric) THEN 'SILVER'::text
            ELSE 'BRONZE'::text
        END AS lifetime_value_tier
   FROM (ecomm.customers c
     LEFT JOIN ecomm.orders o ON (((o.customer_id = c.customer_id) AND ((o.status)::text <> 'CANCELLED'::text))))
  GROUP BY c.customer_id, c.name, c.email;
