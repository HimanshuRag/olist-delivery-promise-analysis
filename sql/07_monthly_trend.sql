-- 07_monthly_trend.sql
-- Monthly trend of late-delivery rate and review score, with month-on-month change.

WITH m AS (
    SELECT purchase_month,
           COUNT(*)                                   AS orders,
           AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END) AS late_rate,
           AVG(review_score)                          AS avg_review_score
    FROM analysis_orders
    GROUP BY purchase_month
)
SELECT purchase_month,
       orders,
       ROUND(late_rate, 3)                                               AS late_rate,
       ROUND(late_rate - LAG(late_rate) OVER (ORDER BY purchase_month), 3) AS mom_change_late_rate,
       ROUND(AVG(late_rate) OVER (ORDER BY purchase_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 3) AS late_rate_3m_avg,
       ROUND(avg_review_score, 2)                                        AS avg_review_score
FROM m
ORDER BY purchase_month;
