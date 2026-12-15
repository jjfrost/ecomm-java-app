CREATE VIEW "ecomm"."product_sales_mv" ("product_id", "product_name", "category_id", "units_sold", "order_count", "gross_revenue", "net_revenue", "average_unit_price", "last_sold_at") AS
 SELECT product_id,
    product_name,
    category_id,
    units_sold,
    order_count,
    gross_revenue,
    net_revenue,
    average_unit_price,
    last_sold_at
   FROM ecomm.migration_missing_product_sales_mv() migration_missing_product_sales_mv(product_id, product_name, category_id, units_sold, order_count, gross_revenue, net_revenue, average_unit_price, last_sold_at);
