-- 05_stage_breakdown.sql
-- Where in the fulfilment journey do late orders lose time?
-- Stages: approval (purchase -> payment approved), seller handling (approved -> handed to carrier),
--         carrier transit (handed to carrier -> delivered to customer).

SELECT
    CASE WHEN is_late THEN 'Late' ELSE 'On time or early' END  AS delivery_outcome,
    COUNT(*)                                                  AS orders,
    ROUND(AVG(approval_days), 2)                              AS avg_approval_days,
    ROUND(AVG(handling_days), 2)                              AS avg_handling_days,
    ROUND(AVG(transit_days), 2)                               AS avg_transit_days,
    ROUND(MEDIAN(handling_days), 2)                           AS median_handling_days,
    ROUND(MEDIAN(transit_days), 2)                            AS median_transit_days,
    ROUND(AVG(total_days), 2)                                 AS avg_total_days,
    ROUND(AVG(promised_days), 2)                              AS avg_promised_days,
    ROUND(AVG(CASE WHEN seller_late_handoff THEN 1.0 WHEN seller_late_handoff IS NULL THEN NULL ELSE 0 END), 3) AS seller_late_handoff_rate
FROM analysis_orders
GROUP BY 1
ORDER BY 1 DESC;

-- Gap between late and on-time orders by stage, and each stage's share of the total gap.
WITH s AS (
    SELECT is_late, AVG(approval_days) AS a, AVG(handling_days) AS h, AVG(transit_days) AS t
    FROM analysis_orders GROUP BY is_late
),
g AS (
    SELECT
        MAX(CASE WHEN is_late THEN a END) - MAX(CASE WHEN NOT is_late THEN a END) AS approval_gap,
        MAX(CASE WHEN is_late THEN h END) - MAX(CASE WHEN NOT is_late THEN h END) AS handling_gap,
        MAX(CASE WHEN is_late THEN t END) - MAX(CASE WHEN NOT is_late THEN t END) AS transit_gap
    FROM s
)
SELECT stage, ROUND(gap_days, 2) AS gap_days,
       ROUND(gap_days / (approval_gap + handling_gap + transit_gap), 3) AS share_of_gap
FROM g,
LATERAL (VALUES ('Approval', approval_gap), ('Seller handling', handling_gap), ('Carrier transit', transit_gap)) v(stage, gap_days)
ORDER BY gap_days DESC;
