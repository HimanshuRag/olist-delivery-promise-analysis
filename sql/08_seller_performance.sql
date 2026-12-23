-- 08_seller_performance.sql
-- Seller dispatch discipline and a shortlist of underperforming sellers for seller management.

-- A. Late-delivery rate by whether the seller handed the order to the carrier after the shipping limit.
SELECT
    CASE WHEN seller_late_handoff THEN 'Handed off after shipping limit'
         ELSE 'Handed off on time' END                AS seller_handoff,
    COUNT(*)                                          AS orders,
    ROUND(AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END), 3) AS late_delivery_rate,
    ROUND(AVG(review_score), 2)                       AS avg_review_score
FROM analysis_orders
WHERE seller_late_handoff IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- B. Late orders in which the seller missed the shipping limit.
SELECT
    COUNT(*)                                                           AS late_orders,
    SUM(CASE WHEN seller_late_handoff THEN 1 ELSE 0 END)               AS late_orders_with_seller_late_handoff,
    ROUND(AVG(CASE WHEN seller_late_handoff THEN 1.0 ELSE 0 END), 3)   AS share
FROM analysis_orders
WHERE is_late;

-- C. Sellers grouped by order volume, and how many have a late rate of 15% or more.
WITH s AS (
    SELECT seller_id, COUNT(*) AS orders, SUM(CASE WHEN is_late THEN 1 ELSE 0 END) AS late_orders
    FROM seller_orders GROUP BY seller_id
)
SELECT CASE WHEN orders >= 30 THEN '3. 30+ orders'
            WHEN orders >= 10 THEN '2. 10-29 orders'
            ELSE '1. Under 10 orders' END                              AS seller_volume_band,
       COUNT(*)                                                        AS sellers,
       SUM(orders)                                                     AS seller_orders,
       SUM(late_orders)                                                AS late_seller_orders,
       ROUND(SUM(late_orders) * 1.0 / SUM(orders), 3)                   AS late_rate,
       SUM(CASE WHEN late_orders * 1.0 / orders >= 0.15 THEN 1 ELSE 0 END) AS sellers_with_late_rate_15pct_plus
FROM s
GROUP BY 1
ORDER BY 1;

-- D. Shortlist: sellers with 30+ orders and a late-delivery rate of 15% or more.
WITH s AS (
    SELECT seller_id,
           COUNT(*)                                                        AS orders,
           SUM(CASE WHEN is_late THEN 1 ELSE 0 END)                        AS late_orders,
           AVG(CASE WHEN seller_late_handoff THEN 1.0 WHEN seller_late_handoff IS NULL THEN NULL ELSE 0 END) AS handoff_late_rate,
           AVG(review_score)                                               AS avg_review_score
    FROM seller_orders GROUP BY seller_id
)
SELECT seller_id, orders, late_orders,
       ROUND(late_orders * 1.0 / orders, 3)  AS late_rate,
       ROUND(handoff_late_rate, 3)           AS seller_late_handoff_rate,
       ROUND(avg_review_score, 2)            AS avg_review_score
FROM s
WHERE orders >= 30 AND late_orders * 1.0 / orders >= 0.15
ORDER BY late_orders DESC, seller_id;
