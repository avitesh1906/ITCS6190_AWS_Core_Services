-- Query 1 - Basic Table Exploration
-- Retrieves the first 10 records from the Glue Data Catalog table.
SELECT *
FROM raw_data
LIMIT 10;

-- Query 2 - Orders by Product Category
-- Returns the number of orders in each product category.
SELECT category,
       COUNT(*) AS total_orders
FROM raw_data
GROUP BY category
ORDER BY total_orders DESC
LIMIT 10;

-- Query 3 - Revenue and Quantity by Fulfilment Method
-- Shows fulfilment method, total orders, units sold, and revenue.
-- Cancelled and pending orders are excluded.
SELECT fulfilment,
       COUNT(*) AS total_orders,
       SUM(qty) AS total_units_sold,
       SUM(amount) AS total_revenue
FROM raw_data
WHERE LOWER(status) NOT LIKE '%cancelled%'
  AND LOWER(status) NOT LIKE '%pending%'
GROUP BY fulfilment
ORDER BY total_revenue DESC
LIMIT 10;

-- Query 4 - Monthly Sales Trend
-- Groups completed sales by month and sorts from earliest to latest.
SELECT DATE_FORMAT(DATE_PARSE(date, '%m-%d-%y'), '%Y-%m') AS sales_month,
       COUNT(*) AS total_orders,
       SUM(amount) AS total_revenue
FROM raw_data
WHERE LOWER(status) NOT LIKE '%cancelled%'
  AND LOWER(status) NOT LIKE '%pending%'
GROUP BY DATE_FORMAT(DATE_PARSE(date, '%m-%d-%y'), '%Y-%m')
ORDER BY sales_month
LIMIT 10;

-- Query 5 - Top 5 Best-Selling SKUs per Category
-- Ranks SKUs by total revenue inside each product category.
-- Cancelled, pending, and zero-quantity orders are excluded.
WITH sku_sales AS (
    SELECT category,
           sku,
           SUM(amount) AS total_revenue,
           SUM(qty) AS total_units_sold
    FROM raw_data
    WHERE LOWER(status) NOT LIKE '%cancelled%'
      AND LOWER(status) NOT LIKE '%pending%'
      AND qty > 0
    GROUP BY category, sku
),
ranked_skus AS (
    SELECT category,
           sku,
           total_revenue,
           total_units_sold,
           ROW_NUMBER() OVER (
               PARTITION BY category
               ORDER BY total_revenue DESC
           ) AS rank
    FROM sku_sales
)
SELECT category,
       sku,
       total_revenue,
       total_units_sold,
       rank
FROM ranked_skus
WHERE rank <= 5
ORDER BY category, rank
LIMIT 10;
