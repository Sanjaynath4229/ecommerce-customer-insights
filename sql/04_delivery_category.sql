-- ============================================================
-- 04_delivery_category.sql — Delivery vs reviews + categories
-- Late = delivered_at after estimated_delivery_at.
-- ============================================================

-- Average review score: on-time vs late deliveries
SELECT
    CASE WHEN o.delivered_at <= o.estimated_delivery_at
         THEN 'On time' ELSE 'Late' END          AS delivery_bucket,
    COUNT(DISTINCT o.order_id)                   AS orders,
    ROUND(AVG(r.review_score), 2)                AS avg_review_score,
    ROUND(100.0 * COUNT(*) FILTER (WHERE r.review_score <= 2)
          / NULLIF(COUNT(r.review_id), 0), 1)    AS pct_low_scores
FROM orders o
JOIN reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.delivered_at IS NOT NULL
  AND o.estimated_delivery_at IS NOT NULL
GROUP BY delivery_bucket;

-- Review score by days late (finer buckets for a bar chart)
SELECT
    CASE
        WHEN o.delivered_at <= o.estimated_delivery_at THEN 'On time / early'
        WHEN o.delivered_at <= o.estimated_delivery_at + INTERVAL '3 days'
            THEN '1-3 days late'
        WHEN o.delivered_at <= o.estimated_delivery_at + INTERVAL '7 days'
            THEN '4-7 days late'
        ELSE 'More than 7 days late'
    END                                          AS lateness,
    COUNT(DISTINCT o.order_id)                   AS orders,
    ROUND(AVG(r.review_score), 2)                AS avg_review_score
FROM orders o
JOIN reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.delivered_at IS NOT NULL
  AND o.estimated_delivery_at IS NOT NULL
GROUP BY lateness;

-- Overall delivery performance
SELECT
    ROUND(AVG(EXTRACT(EPOCH FROM (delivered_at - purchased_at))
              / 86400.0), 1)                     AS avg_delivery_days,
    ROUND(100.0 * COUNT(*) FILTER
              (WHERE delivered_at > estimated_delivery_at)
          / NULLIF(COUNT(*), 0), 1)              AS pct_late
FROM orders
WHERE order_status = 'delivered'
  AND delivered_at IS NOT NULL
  AND estimated_delivery_at IS NOT NULL;

-- Category performance: revenue, orders, price, review score
SELECT
    COALESCE(p.category, 'Unknown')              AS category,
    COUNT(DISTINCT oi.order_id)                  AS orders,
    SUM(oi.price)                                AS revenue,
    ROUND(AVG(oi.price), 2)                      AS avg_item_price,
    ROUND(AVG(r.review_score), 2)                AS avg_review_score
FROM order_items oi
JOIN orders o    ON o.order_id = oi.order_id
JOIN products p  ON p.product_id = oi.product_id
LEFT JOIN reviews r ON r.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY revenue DESC
LIMIT 15;

-- Freight burden by category: freight as % of item price
SELECT
    COALESCE(p.category, 'Unknown')              AS category,
    ROUND(100.0 * SUM(oi.freight_value)
          / NULLIF(SUM(oi.price), 0), 1)         AS freight_pct_of_price,
    ROUND(AVG(oi.freight_value), 2)              AS avg_freight
FROM order_items oi
JOIN orders o   ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY freight_pct_of_price DESC
LIMIT 15;

-- Cancellation rate by month (operations health check)
SELECT
    DATE_TRUNC('month', purchased_at)::date      AS month,
    COUNT(*)                                     AS orders,
    ROUND(100.0 * COUNT(*) FILTER
              (WHERE order_status = 'cancelled')
          / NULLIF(COUNT(*), 0), 2)              AS cancelled_pct
FROM orders
GROUP BY month
ORDER BY month;
