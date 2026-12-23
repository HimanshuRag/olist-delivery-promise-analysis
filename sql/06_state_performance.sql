-- 06_state_performance.sql
-- Delivery-promise performance by customer state, with each state's contribution to all late orders.
-- Only states with at least 300 delivered orders are ranked, to avoid small-sample noise.

WITH by_state AS (
    SELECT customer_state,
           COUNT(*)                                          AS orders,
           SUM(CASE WHEN is_late THEN 1 ELSE 0 END)          AS late_orders,
           AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END)        AS late_rate,
           AVG(transit_days)                                 AS avg_transit_days,
           AVG(promised_days)                                AS avg_promised_days,
           AVG(review_score)                                 AS avg_review_score
    FROM analysis_orders
    GROUP BY customer_state
)
SELECT
    customer_state,
    orders,
    late_orders,
    ROUND(late_rate, 3)                                                          AS late_rate,
    ROUND(late_rate / (SELECT AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END) FROM analysis_orders), 2) AS late_rate_vs_overall,
    ROUND(late_orders * 1.0 / SUM(late_orders) OVER (), 3)                        AS share_of_all_late_orders,
    ROUND(SUM(late_orders) OVER (ORDER BY late_orders DESC, customer_state
                                 ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 1.0
          / SUM(late_orders) OVER (), 3)                                         AS cumulative_share_of_late_orders,
    ROUND(avg_transit_days, 1)                                                   AS avg_transit_days,
    ROUND(avg_promised_days, 1)                                                  AS avg_promised_days,
    ROUND(avg_review_score, 2)                                                   AS avg_review_score,
    orders >= 300                                                                AS ranked
FROM by_state
ORDER BY late_orders DESC, customer_state;
