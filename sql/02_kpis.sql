-- ============================================================
-- 02_kpis.sql — Headline KPIs and monthly trend
-- Revenue = item price on DELIVERED orders (freight excluded).
-- ============================================================

-- Headline KPI card numbers for the dashboard overview page
WITH delivered AS (
    SELECT o.order_id, o.customer_id
    FROM orders o
    WHERE o.order_status = 'delivered'
),
revenue AS (
    SELECT SUM(oi.price) AS total_revenue
    FROM order_items oi
    JOIN delivered d ON d.order_id = oi.order_id
)
SELECT
    (SELECT total_revenue FROM revenue)                    AS total_revenue,
    COUNT(DISTINCT order_id)                               AS delivered_orders,
    COUNT(DISTINCT customer_id)                            AS customers,
    (SELECT total_revenue FROM revenue)
        / NULLIF(COUNT(DISTINCT order_id), 0)              AS avg_order_value
FROM delivered;

-- Average review score and share of 5-star / 1-star reviews
SELECT
    ROUND(AVG(review_score), 2)                                        AS avg_score,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 5)
          / NULLIF(COUNT(*), 0), 1)                                    AS pct_five_star,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score = 1)
          / NULLIF(COUNT(*), 0), 1)                                    AS pct_one_star
FROM reviews;

-- Monthly revenue, orders and AOV trend (line chart)
SELECT
    DATE_TRUNC('month', o.purchased_at)::date AS month,
    COUNT(DISTINCT o.order_id)                AS orders,
    SUM(oi.price)                             AS revenue,
    ROUND(SUM(oi.price)
          / NULLIF(COUNT(DISTINCT o.order_id), 0), 2) AS aov
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY month
ORDER BY month;

-- Month-over-month revenue growth %
WITH monthly AS (
    SELECT DATE_TRUNC('month', o.purchased_at)::date AS month,
           SUM(oi.price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY month
)
SELECT month, revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 1) AS growth_pct
FROM monthly
ORDER BY month;

-- Repeat purchase rate: customers with 2+ delivered orders
WITH per_customer AS (
    SELECT customer_id, COUNT(*) AS orders
    FROM orders
    WHERE order_status = 'delivered'
    GROUP BY customer_id
)
SELECT
    COUNT(*)                                            AS customers,
    COUNT(*) FILTER (WHERE orders >= 2)                 AS repeat_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE orders >= 2)
          / NULLIF(COUNT(*), 0), 2)                     AS repeat_rate_pct
FROM per_customer;

-- Top customer states by revenue (map / bar chart)
SELECT c.state,
       COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.price)              AS revenue
FROM orders o
JOIN customers c   ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.state
ORDER BY revenue DESC
LIMIT 10;
