# Hands-on AWS Core Services

This repository contains my submission for the Hands-on AWS Core Services exercise. The goal was to build a small serverless analytics workflow using Amazon S3, AWS Glue, the Glue Data Catalog, and Amazon Athena.

## Architecture

The workflow I followed was:

1. Uploaded the Kaggle CSV dataset to Amazon S3 under the `raw-data/` folder.
2. Created an IAM role for AWS Glue with Glue service permissions and S3 read access.
3. Created a Glue database and ran a Glue crawler on the S3 raw data folder.
4. Used the generated Glue Data Catalog table in Athena.
5. Ran SQL queries in Athena and stored the query outputs in the `processed-data/` S3 folder.

## Repository Contents

| Path | Description |
|---|---|
| `sql/athena_queries.sql` | SQL script containing all five Athena queries. |
| `results/query_1_basic_table_exploration.csv` | CSV output for Query 1. |
| `results/query_2_orders_by_product_category.csv` | CSV output for Query 2. |
| `results/query_3_revenue_quantity_by_fulfilment.csv` | CSV output for Query 3. |
| `results/query_4_monthly_sales_trend.csv` | CSV output for Query 4. |
| `results/query_5_top_5_skus_per_category.csv` | CSV output for Query 5. |
| `screenshots/` | Screenshots for IAM role and S3 buckets/results. |

## Athena Queries

### Query 1 - Basic Table Exploration

This query retrieves the first 10 rows from the `raw_data` table. I used it to confirm that Athena could read the Glue table correctly.

```sql
SELECT *
FROM raw_data
LIMIT 10;
```

### Query 2 - Orders by Product Category

This query counts how many orders were placed in each product category. It helps show which categories had the highest order volume.

```sql
SELECT category,
       COUNT(*) AS total_orders
FROM raw_data
GROUP BY category
ORDER BY total_orders DESC
LIMIT 10;
```

### Query 3 - Revenue and Quantity by Fulfilment Method

This query compares fulfilment methods by total orders, total units sold, and total revenue. Cancelled and pending orders were excluded so the totals focus on completed sales activity.

```sql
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
```

### Query 4 - Monthly Sales Trend

This query groups sales by month and shows the number of orders and total revenue for each month. Cancelled and pending orders were excluded.

```sql
SELECT DATE_FORMAT(DATE_PARSE(date, '%m-%d-%y'), '%Y-%m') AS sales_month,
       COUNT(*) AS total_orders,
       SUM(amount) AS total_revenue
FROM raw_data
WHERE LOWER(status) NOT LIKE '%cancelled%'
  AND LOWER(status) NOT LIKE '%pending%'
GROUP BY DATE_FORMAT(DATE_PARSE(date, '%m-%d-%y'), '%Y-%m')
ORDER BY sales_month
LIMIT 10;
```

### Query 5 - Top 5 Best-Selling SKUs per Category

This query ranks SKUs inside each category by total revenue. It excludes cancelled orders, pending orders, and rows where quantity is zero.

```sql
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
```

## Results Summary

Query 1 confirmed that the `raw_data` table was accessible in Athena. Query 2 showed that the highest order counts were in product categories such as `Set` and `kurta`. Query 3 showed that both Amazon and Merchant fulfilment methods generated revenue, with Amazon fulfilment producing the higher total revenue in the exported result. Query 4 showed the monthly sales trend across March, April, May, and June 2022. Query 5 identified top revenue-generating SKUs within each product category.

## Screenshots

### IAM Role

The IAM screenshot shows the Glue role and attached policies used by the crawler.

![IAM role with Glue trust relationship and policies](screenshots/iam_role_glue_policies.png)

### S3 Buckets

The first S3 screenshot shows the raw data location with the uploaded CSV.

![S3 raw data bucket](screenshots/s3_raw_data_bucket.png)

The second S3 screenshot shows the Athena output files stored in the processed data folder.

![S3 processed data results](screenshots/s3_processed_data_results.png)

### CloudWatch

CloudWatch monitoring was required in the submission instructions, but I do not currently have a CloudWatch screenshot in the provided screenshot folder. Add the CloudWatch screenshot here before the final GitHub submission.

```md
![CloudWatch screenshot](screenshots/cloudwatch.png)
```

## Approach

I used S3 as the storage layer, Glue as the metadata/cataloging layer, and Athena as the query layer. After uploading the dataset to S3, I ran the Glue crawler to infer the CSV schema and create the table. Then I ran the required SQL queries in Athena with `LIMIT 10` applied to each query and downloaded the CSV results for submission.
