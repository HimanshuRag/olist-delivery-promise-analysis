-- 00_load.sql
-- Load the raw Olist CSVs into DuckDB tables.
-- The {{data_dir}} placeholder is replaced by src/run_analysis.py.

CREATE OR REPLACE TABLE orders AS
SELECT * FROM read_csv('{{data_dir}}/olist_orders_dataset.csv', header = true,
    types = {'order_purchase_timestamp': 'TIMESTAMP', 'order_approved_at': 'TIMESTAMP',
             'order_delivered_carrier_date': 'TIMESTAMP', 'order_delivered_customer_date': 'TIMESTAMP',
             'order_estimated_delivery_date': 'TIMESTAMP'});

CREATE OR REPLACE TABLE order_items AS
SELECT * FROM read_csv('{{data_dir}}/olist_order_items_dataset.csv', header = true,
    types = {'shipping_limit_date': 'TIMESTAMP'});

CREATE OR REPLACE TABLE order_reviews AS
SELECT * FROM read_csv('{{data_dir}}/olist_order_reviews_dataset.csv', header = true);

CREATE OR REPLACE TABLE customers AS
SELECT * FROM read_csv('{{data_dir}}/olist_customers_dataset.csv', header = true);

CREATE OR REPLACE TABLE sellers AS
SELECT * FROM read_csv('{{data_dir}}/olist_sellers_dataset.csv', header = true);
