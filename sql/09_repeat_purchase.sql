-- 09_repeat_purchase.sql
-- Does a late first delivery reduce the chance the customer buys again within 180 days?
-- Cohort: customers whose first delivered order (in the analysis window) was placed before 2018-03-01,
-- so every customer has a full 180-day follow-up inside the data.

WITH first_orders AS (
    SELECT customer_unique_id, order_id, order_purchase_timestamp, is_late
    FROM (
        SELECT customer_unique_id, order_id, order_purchase_timestamp, is_late,
               ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                                  ORDER BY order_purchase_timestamp, order_id) AS rn
        FROM analysis_orders
    )
    WHERE rn = 1
      AND order_purchase_timestamp < TIMESTAMP '2018-03-01'
),
all_orders AS (   -- any later order by the same person, whatever its status
    SELECT c.customer_unique_id, o.order_id, o.order_purchase_timestamp
    FROM orders o JOIN customers c USING (customer_id)
),
flagged AS (
    SELECT f.customer_unique_id,
           f.is_late,
           MAX(CASE WHEN a.order_purchase_timestamp > f.order_purchase_timestamp
                     AND a.order_purchase_timestamp <= f.order_purchase_timestamp + INTERVAL 180 DAY
                    THEN 1 ELSE 0 END) AS repeat_within_180d
    FROM first_orders f
    JOIN all_orders a USING (customer_unique_id)
    GROUP BY f.customer_unique_id, f.is_late
)
SELECT CASE WHEN is_late THEN 'First delivery late' ELSE 'First delivery on time or early' END AS first_delivery,
       COUNT(*)                                   AS customers,
       SUM(repeat_within_180d)                    AS repeat_customers,
       ROUND(AVG(repeat_within_180d), 4)           AS repeat_rate_180d
FROM flagged
GROUP BY 1
ORDER BY 1;
