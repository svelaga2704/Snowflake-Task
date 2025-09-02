USE DATABASE retail_dw;
USE SCHEMA staging;
-- Customers Staging Table
CREATE OR REPLACE TABLE customers_stg (
  customer_id STRING,
  first_name STRING,
  last_name STRING,
  email STRING,
  city STRING,
  country STRING
);

-- Products Staging Table
CREATE OR REPLACE TABLE products_stg (
  product_id STRING,
  product_name STRING,
  category STRING,
  price NUMBER
);

-- Sales Staging Table
CREATE OR REPLACE TABLE sales_stg (
  sale_id STRING,
  customer_id STRING,
  product_id STRING,
  sale_date DATE,
  quantity INT
);

SHOW TABLES IN SCHEMA staging;
--This Will Show the tables created in the staging schema

CREATE OR REPLACE STREAM sales_stg_stream 
ON TABLE staging.sales_stg
APPEND_ONLY = TRUE;
--This will create a stream on the sales_stg table to capture new inserts

INSERT INTO sales_stg 
VALUES ('S6', 'C2', 'P1', '2025-08-06', 2);
-- Query the stream to see the new record

SELECT * FROM sales_stg_stream;
--This will show the new record inserted into the sales_stg table



