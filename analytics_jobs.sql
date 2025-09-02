-----------------------------------------
-- JOB 1: Create Dimension + Fact Tables
-----------------------------------------
CREATE OR REPLACE TABLE analytics.dim_customers (
  customer_sk INT AUTOINCREMENT,
  customer_id STRING,
  first_name STRING,
  last_name STRING,
  email STRING,
  city STRING,
  country STRING,
  effective_date DATE,
  end_date DATE,
  is_current BOOLEAN
);

CREATE OR REPLACE TABLE analytics.dim_products (
  product_sk INT AUTOINCREMENT,
  product_id STRING,
  product_name STRING,
  category STRING,
  price NUMBER
);

CREATE OR REPLACE TABLE analytics.fact_sales (
  sale_id STRING,
  customer_sk INT,
  product_sk INT,
  sale_date DATE,
  quantity INT
);


-----------------------------------------
-- JOB 2: Initial Load into Dimensions
-----------------------------------------
INSERT INTO analytics.dim_customers 
(customer_id, first_name, last_name, email, city, country, effective_date, end_date, is_current)
SELECT customer_id, first_name, last_name, email, city, country, CURRENT_DATE, NULL, TRUE
FROM staging.customers_stg;

INSERT INTO analytics.dim_products (product_id, product_name, category, price)
SELECT product_id, product_name, category, price
FROM staging.products_stg;


-----------------------------------------
-- JOB 3: Initial Load into Fact Table
-----------------------------------------
INSERT INTO analytics.fact_sales (sale_id, customer_sk, product_sk, sale_date, quantity)
SELECT s.sale_id, c.customer_sk, p.product_sk, s.sale_date, s.quantity
FROM staging.sales_stg s
JOIN analytics.dim_customers c 
    ON s.customer_id = c.customer_id AND c.is_current = TRUE
JOIN analytics.dim_products p 
    ON s.product_id = p.product_id;


-----------------------------------------
-- JOB 4: Verification Queries (Star Schema)
-----------------------------------------
SELECT * FROM analytics.dim_customers;
SELECT * FROM analytics.dim_products;
SELECT * FROM analytics.fact_sales;


-----------------------------------------
-- JOB 5: SCD Type 2 Update (Customer History)
-----------------------------------------
-- Step 1: Expire the old record
UPDATE analytics.dim_customers
SET end_date = CURRENT_DATE, 
    is_current = FALSE
WHERE customer_id = 'C1'
  AND is_current = TRUE;

-- Step 2: Insert the new record with updated info
INSERT INTO analytics.dim_customers
(customer_id, first_name, last_name, email, city, country, effective_date, end_date, is_current)
VALUES ('C1', 'John', 'Doe', 'john@example.com', 'Boston', 'USA', CURRENT_DATE, NULL, TRUE);

-- Verify history for customer C1
SELECT * FROM analytics.dim_customers WHERE customer_id = 'C1';


-----------------------------------------
-- JOB 6: Create CDC Task (New Sales Ingestion)
-----------------------------------------
CREATE OR REPLACE TASK load_new_sales
WAREHOUSE = compute_wh
SCHEDULE = '1 minute'
AS
INSERT INTO analytics.fact_sales (sale_id, customer_sk, product_sk, sale_date, quantity)
SELECT s.sale_id, c.customer_sk, p.product_sk, s.sale_date, s.quantity
FROM staging.sales_stg s
JOIN analytics.dim_customers c 
    ON s.customer_id = c.customer_id AND c.is_current = TRUE
JOIN analytics.dim_products p 
    ON s.product_id = p.product_id;

-- Enable the Task
ALTER TASK load_new_sales RESUME;


-----------------------------------------
-- JOB 7: Verification Queries (CDC + Task)
-----------------------------------------
USE SCHEMA analytics;

-- Check if new sales inserted (example: S6)
SELECT * FROM fact_sales WHERE sale_id = 'S6';

-- Check Task Execution History
SELECT *
FROM table(information_schema.task_history())
WHERE name = 'LOAD_NEW_SALES'
ORDER BY scheduled_time DESC;

--Provide secure, optimized views for analysts
CREATE OR REPLACE SECURE VIEW analytics.vw_sales_summary AS
SELECT p.category, SUM(f.quantity * p.price) AS total_sales
FROM analytics.fact_sales f
JOIN analytics.dim_products p 
     ON f.product_sk = p.product_sk
GROUP BY p.category;

SELECT * FROM analytics.vw_sales_summary;

