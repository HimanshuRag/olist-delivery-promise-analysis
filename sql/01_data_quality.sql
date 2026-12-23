-- 01_data_quality.sql
-- Data-quality checks run before any KPI is calculated.
-- Each row is one check: the rule, how many records break it, and how the analysis handles it.

WITH delivered AS (
    SELECT * FROM orders WHERE order_status = 'delivered'
)
SELECT * FROM (
    SELECT 1 AS check_id, 'Orders: order_id is unique' AS rule,
           (SELECT COUNT(*) - COUNT(DISTINCT order_id) FROM orders) AS exceptions,
           'Reject duplicates if any' AS handling
    UNION ALL
    SELECT 2, 'Delivered orders missing a customer delivery date',
           (SELECT COUNT(*) FROM delivered WHERE order_delivered_customer_date IS NULL),
           'Excluded: lateness cannot be measured'
    UNION ALL
    SELECT 3, 'Delivered orders missing carrier hand-off or approval timestamp',
           (SELECT COUNT(*) FROM delivered WHERE order_delivered_carrier_date IS NULL OR order_approved_at IS NULL),
           'Kept for promise KPIs; excluded from stage timing only'
    UNION ALL
    SELECT 4, 'Delivered orders where customer delivery is before carrier hand-off',
           (SELECT COUNT(*) FROM delivered WHERE order_delivered_customer_date < order_delivered_carrier_date),
           'Flagged: stage timing set to NULL for these orders'
    UNION ALL
    SELECT 5, 'Delivered orders where carrier hand-off is before payment approval',
           (SELECT COUNT(*) FROM delivered WHERE order_delivered_carrier_date < order_approved_at),
           'Flagged: stage timing set to NULL for these orders'
    UNION ALL
    SELECT 6, 'Orders with no line items',
           (SELECT COUNT(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.order_id)),
           'Kept; seller and value fields are NULL'
    UNION ALL
    SELECT 7, 'Orders with more than one seller',
           (SELECT COUNT(*) FROM (SELECT order_id FROM order_items GROUP BY order_id HAVING COUNT(DISTINCT seller_id) > 1)),
           'Counted once per seller in the seller view'
    UNION ALL
    SELECT 8, 'Orders with more than one review',
           (SELECT COUNT(*) FROM (SELECT order_id FROM order_reviews GROUP BY order_id HAVING COUNT(*) > 1)),
           'Resolved: latest review per order is used'
    UNION ALL
    SELECT 9, 'Reviews whose order_id is not in orders',
           (SELECT COUNT(*) FROM order_reviews r WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.order_id = r.order_id)),
           'Ignored'
    UNION ALL
    SELECT 10, 'Orders placed before 2017-01-01 or from 2018-09-01 (incomplete months)',
           (SELECT COUNT(*) FROM orders WHERE order_purchase_timestamp < TIMESTAMP '2017-01-01'
                                          OR order_purchase_timestamp >= TIMESTAMP '2018-09-01'),
           'Excluded from the analysis window'
    UNION ALL
    SELECT 11, 'Orders not in delivered status (cancelled, shipped, unavailable, etc.)',
           (SELECT COUNT(*) FROM orders WHERE order_status <> 'delivered'),
           'Excluded: no customer delivery date to compare with the promise'
)
ORDER BY check_id;
