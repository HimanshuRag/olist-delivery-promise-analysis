-- 04_review_by_lateness.sql
-- Customer satisfaction by delivery outcome and by how early or late the order arrived.

-- A. On time vs late
SELECT
    CASE WHEN is_late THEN 'Late' ELSE 'On time or early' END          AS delivery_outcome,
    COUNT(*)                                                          AS orders,
    COUNT(review_score)                                               AS reviewed_orders,
    ROUND(AVG(review_score), 2)                                       AS avg_review_score,
    ROUND(AVG(CASE WHEN review_score <= 2 THEN 1.0 WHEN review_score IS NULL THEN NULL ELSE 0 END), 3) AS low_review_share,
    ROUND(AVG(CASE WHEN review_score = 5 THEN 1.0 WHEN review_score IS NULL THEN NULL ELSE 0 END), 3)  AS five_star_share
FROM analysis_orders
GROUP BY 1
ORDER BY 1 DESC;

-- B. Buckets of days relative to the promise
SELECT
    CASE
        WHEN days_vs_promise <= -15 THEN '1. 15+ days early'
        WHEN days_vs_promise <=  -8 THEN '2. 8-14 days early'
        WHEN days_vs_promise <=  -1 THEN '3. 1-7 days early'
        WHEN days_vs_promise =    0 THEN '4. On promised day'
        WHEN days_vs_promise <=   3 THEN '5. 1-3 days late'
        WHEN days_vs_promise <=   7 THEN '6. 4-7 days late'
        WHEN days_vs_promise <=  14 THEN '7. 8-14 days late'
        ELSE                             '8. 15+ days late'
    END                                                               AS promise_bucket,
    COUNT(*)                                                          AS orders,
    ROUND(COUNT(*) * 1.0 / SUM(COUNT(*)) OVER (), 4)                   AS share_of_orders,
    ROUND(AVG(review_score), 2)                                       AS avg_review_score,
    ROUND(AVG(CASE WHEN review_score <= 2 THEN 1.0 WHEN review_score IS NULL THEN NULL ELSE 0 END), 3) AS low_review_share
FROM analysis_orders
GROUP BY 1
ORDER BY 1;

-- C. Share of all low reviews (1-2 stars) that come from late orders
SELECT
    SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END)                               AS low_reviews,
    SUM(CASE WHEN review_score <= 2 AND is_late THEN 1 ELSE 0 END)                   AS low_reviews_from_late_orders,
    ROUND(SUM(CASE WHEN review_score <= 2 AND is_late THEN 1 ELSE 0 END) * 1.0
          / SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END), 3)                   AS share_of_low_reviews_from_late_orders,
    ROUND(AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END), 3)                             AS late_share_of_orders
FROM analysis_orders
WHERE review_score IS NOT NULL;
