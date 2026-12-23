-- 03_kpi_summary.sql
-- Headline delivery-promise KPIs (definitions in docs/kpi_dictionary.md).

SELECT
    COUNT(*)                                                          AS delivered_orders,
    SUM(CASE WHEN is_late THEN 1 ELSE 0 END)                           AS late_orders,
    ROUND(AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END), 4)               AS late_delivery_rate,
    ROUND(1 - AVG(CASE WHEN is_late THEN 1.0 ELSE 0 END), 4)           AS on_time_delivery_rate,
    ROUND(AVG(CASE WHEN is_late THEN days_vs_promise END), 2)          AS avg_days_late_when_late,
    ROUND(MEDIAN(CASE WHEN is_late THEN days_vs_promise END), 2)       AS median_days_late_when_late,
    ROUND(AVG(total_days), 2)                                         AS avg_delivery_days,
    ROUND(MEDIAN(total_days), 2)                                      AS median_delivery_days,
    ROUND(AVG(promised_days), 2)                                      AS avg_promised_days,
    ROUND(AVG(days_vs_promise), 2)                                    AS avg_days_vs_promise,
    ROUND(AVG(review_score), 3)                                       AS avg_review_score,
    ROUND(AVG(CASE WHEN review_score <= 2 THEN 1.0 WHEN review_score IS NULL THEN NULL ELSE 0 END), 4) AS low_review_share,
    COUNT(*) - COUNT(review_score)                                    AS orders_without_review
FROM analysis_orders;
