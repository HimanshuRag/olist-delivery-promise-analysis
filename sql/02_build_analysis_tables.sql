-- 02_build_analysis_tables.sql
-- Build the order-level analysis table and supporting views.
-- Grain of analysis_orders: one row per delivered order placed Jan 2017 - Aug 2018.

-- Latest review per order (some orders have more than one review).
CREATE OR REPLACE VIEW review_per_order AS
SELECT order_id, review_score
FROM (
    SELECT order_id, review_score,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_timestamp DESC, review_creation_date DESC, review_id DESC) AS rn
    FROM order_reviews
)
WHERE rn = 1;

-- Order-level item summary.
CREATE OR REPLACE VIEW order_item_summary AS
SELECT order_id,
       COUNT(*)                    AS item_count,
       COUNT(DISTINCT seller_id)   AS seller_count,
       SUM(price)                  AS items_value,
       SUM(freight_value)          AS freight_value,
       MAX(shipping_limit_date)    AS shipping_limit_date   -- latest dispatch deadline on the order
FROM order_items
GROUP BY order_id;

CREATE OR REPLACE TABLE analysis_orders AS
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    o.order_purchase_timestamp,
    STRFTIME(o.order_purchase_timestamp, '%Y-%m')                          AS purchase_month,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    i.item_count,
    i.seller_count,
    i.items_value,
    i.freight_value,
    i.shipping_limit_date,
    r.review_score,

    -- Promise outcome. The estimated date is stored at 00:00, so compare calendar dates:
    -- an order delivered at any time on the promised day is on time.
    CAST(o.order_delivered_customer_date AS DATE) > CAST(o.order_estimated_delivery_date AS DATE) AS is_late,
    DATE_DIFF('day', CAST(o.order_estimated_delivery_date AS DATE),
                     CAST(o.order_delivered_customer_date AS DATE))        AS days_vs_promise,  -- negative = early

    -- Promised lead time in days.
    DATE_DIFF('day', CAST(o.order_purchase_timestamp AS DATE),
                     CAST(o.order_estimated_delivery_date AS DATE))        AS promised_days,

    -- Stage durations in days. NULL when timestamps are missing or out of sequence.
    CASE WHEN o.order_approved_at >= o.order_purchase_timestamp
         THEN DATE_DIFF('minute', o.order_purchase_timestamp, o.order_approved_at) / 1440.0 END AS approval_days,
    CASE WHEN o.order_delivered_carrier_date >= o.order_approved_at
         THEN DATE_DIFF('minute', o.order_approved_at, o.order_delivered_carrier_date) / 1440.0 END AS handling_days,
    CASE WHEN o.order_delivered_customer_date >= o.order_delivered_carrier_date
         THEN DATE_DIFF('minute', o.order_delivered_carrier_date, o.order_delivered_customer_date) / 1440.0 END AS transit_days,
    DATE_DIFF('minute', o.order_purchase_timestamp, o.order_delivered_customer_date) / 1440.0 AS total_days,

    -- Seller dispatch discipline: handed to carrier after the shipping limit date.
    CASE WHEN o.order_delivered_carrier_date IS NULL OR i.shipping_limit_date IS NULL THEN NULL
         WHEN o.order_delivered_carrier_date > i.shipping_limit_date THEN TRUE ELSE FALSE END AS seller_late_handoff
FROM orders o
JOIN customers c USING (customer_id)
LEFT JOIN order_item_summary i USING (order_id)
LEFT JOIN review_per_order r USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_purchase_timestamp >= TIMESTAMP '2017-01-01'
  AND o.order_purchase_timestamp <  TIMESTAMP '2018-09-01';

-- Seller-order bridge: one row per seller per analysed order.
CREATE OR REPLACE VIEW seller_orders AS
SELECT DISTINCT i.seller_id, a.order_id, a.is_late, a.seller_late_handoff, a.review_score
FROM order_items i
JOIN analysis_orders a USING (order_id);
