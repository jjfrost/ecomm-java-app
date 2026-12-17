CREATE VIEW "ecomm"."product_sales_mv" ("product_id", "product_name", "category_id", "units_sold", "order_count", "gross_revenue", "net_revenue", "average_unit_price", "last_sold_at") AS
 SELECT p.product_id,
    (p.name)::text AS product_name,
    p.category_id,
    (round(COALESCE(s.units_sold, (0)::numeric)))::bigint AS units_sold,
    COALESCE(s.order_count, (0)::bigint) AS order_count,
    COALESCE(s.gross_revenue, (0)::numeric) AS gross_revenue,
    COALESCE(s.gross_revenue, (0)::numeric) AS net_revenue,
    COALESCE((s.gross_revenue / NULLIF(s.units_sold, (0)::numeric)), (0)::numeric) AS average_unit_price,
    (s.last_sold_at)::timestamp with time zone AS last_sold_at
   FROM (ecomm.products p
     LEFT JOIN ( SELECT oi.product_id,
            sum(oi.quantity) AS units_sold,
            count(DISTINCT o.order_id) AS order_count,
            sum((oi.quantity * oi.unit_price)) AS gross_revenue,
            max(o.order_date) AS last_sold_at
           FROM (ecomm.order_items oi
             JOIN ecomm.orders o ON ((o.order_id = oi.order_id)))
          WHERE ((o.status)::text <> 'CANCELLED'::text)
          GROUP BY oi.product_id) s ON ((s.product_id = p.product_id)));
