# Data

**Source:** Olist Brazilian E-Commerce Public Dataset, published by Olist for its data-team hiring challenge:
https://github.com/olist/work-at-olist-data (repository licence: MIT). The same dataset is published on Kaggle as "Brazilian E-Commerce Public Dataset by Olist".

The data is **real, anonymised commercial data** covering orders placed on the Olist marketplace from September 2016 to October 2018. No synthetic data is used in this project.

The raw CSVs are not committed (about 60 MB). Download them with:

```bash
bash scripts/download_data.sh
```

| File | Grain | Used for |
|---|---|---|
| olist_orders_dataset.csv | One row per order | Status, purchase, approval, carrier hand-off, customer delivery and estimated delivery timestamps |
| olist_order_items_dataset.csv | One row per item in an order | Seller, price, freight, shipping limit date |
| olist_order_reviews_dataset.csv | One row per review | Review score (latest review per order) |
| olist_customers_dataset.csv | One row per order-customer | Customer state; `customer_unique_id` identifies a person across orders |
| olist_sellers_dataset.csv | One row per seller | Downloaded for reference; seller location is not used in this analysis |
| olist_products_dataset.csv, olist_order_payments_dataset.csv, product_category_name_translation.csv | – | Downloaded for reference; not used in this analysis |
