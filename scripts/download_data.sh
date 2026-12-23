#!/usr/bin/env bash
# Download the public Olist Brazilian E-Commerce dataset (MIT licence) from
# https://github.com/olist/work-at-olist-data into data/raw/.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data/raw
BASE="https://raw.githubusercontent.com/olist/work-at-olist-data/master/datasets"
for f in olist_orders_dataset olist_order_items_dataset olist_order_reviews_dataset \
         olist_customers_dataset olist_sellers_dataset olist_products_dataset \
         olist_order_payments_dataset product_category_name_translation; do
  echo "downloading $f.csv"
  curl -sSfL -o "data/raw/$f.csv" "$BASE/$f.csv"
done
echo "done"
