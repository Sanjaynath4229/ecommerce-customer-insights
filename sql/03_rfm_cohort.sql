-- ============================================================
-- 03_rfm_cohort.sql — RFM segmentation + cohort retention
-- RFM: Recency (days since last order), Frequency (orders),
-- Monetary (total spend). Scores 1-5 via NTILE quintiles.
-- ============================================================

WITH customer_orders AS (
    SELECT o.customer_id,
           MAX(o.purchased_at)        AS last_order_at,
           COUNT(DISTINCT o.order_id) AS frequency,
           SUM(oi.price)              AS monetary
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.customer_id
),
snapshot AS (
    SELECT MAX(purchased_at) AS snapshot_date FROM orders
),
rfm AS (
    SELECT co.customer_id,
           (s.snapshot_date::date - co.last_order_at::date) AS recency_days,
           co.frequency,
           co.monetary,
           -- lower recency is better, so order descending for the score
           NTILE(5) OVER (ORDER BY (s.snapshot_date::date
                                    - co.last_order_at::date) DESC) AS r_score,
           NTILE(5) OVER (ORDER BY co.frequency)  AS f_score,
           NTILE(5) OVER (ORDER BY co.monetary)   AS m_score
    FROM customer_orders co
    CROSS JOIN snapshot s
)
SELECT customer_id, recency_days, frequency, monetary,
       r_score, f_score, m_score,
       CASE
           WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
           WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal customers'
           WHEN r_score >= 4 AND f_score <= 2 THEN 'New / promising'
           WHEN r_score <= 2 AND f_score >= 3 THEN 'At risk'
           WHEN r_score <= 2 AND f_score <= 2 THEN 'Hibernating'
           ELSE 'Needs attention'
       END AS segment
FROM rfm
ORDER BY monetary DESC;

-- Segment summary for the dashboard (size + revenue share)
WITH customer_orders AS (
    SELECT o.customer_id,
           MAX(o.purchased_at)        AS last_order_at,
           COUNT(DISTINCT o.order_id) AS frequency,
           SUM(oi.price)              AS monetary
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.customer_id
),
snapshot AS (SELECT MAX(purchased_at) AS snapshot_date FROM orders),
rfm AS (
    SELECT co.*,
           NTILE(5) OVER (ORDER BY (s.snapshot_date::date
                                    - co.last_order_at::date) DESC) AS r_score,
           NTILE(5) OVER (ORDER BY co.frequency) AS f_score
    FROM customer_orders co CROSS JOIN snapshot s
),
segmented AS (
    SELECT *,
           CASE
               WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
               WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal customers'
               WHEN r_score >= 4 AND f_score <= 2 THEN 'New / promising'
               WHEN r_score <= 2 AND f_score >= 3 THEN 'At risk'
               WHEN r_score <= 2 AND f_score <= 2 THEN 'Hibernating'
               ELSE 'Needs attention'
           END AS segment
    FROM rfm
)
SELECT segment,
       COUNT(*)        AS customers,
       SUM(monetary)   AS revenue,
       ROUND(100.0 * SUM(monetary)
             / NULLIF(SUM(SUM(monetary)) OVER (), 0), 1) AS revenue_share_pct
FROM segmented
GROUP BY segment
ORDER BY revenue DESC;

-- ============================================================
-- Cohort retention: group customers by first-order month,
-- then track what % order again in each following month.
-- ============================================================

WITH first_order AS (
    SELECT customer_id,
           DATE_TRUNC('month', MIN(purchased_at))::date AS cohort_month
    FROM orders
    WHERE order_status = 'delivered'
    GROUP BY customer_id
),
activity AS (
    SELECT DISTINCT o.customer_id,
           DATE_TRUNC('month', o.purchased_at)::date AS active_month
    FROM orders o
    WHERE o.order_status = 'delivered'
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS customers
    FROM first_order
    GROUP BY cohort_month
)
SELECT f.cohort_month,
       -- months since first order (0 = cohort month itself)
       (EXTRACT(YEAR  FROM a.active_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
     + (EXTRACT(MONTH FROM a.active_month) - EXTRACT(MONTH FROM f.cohort_month))
           AS month_number,
       COUNT(DISTINCT a.customer_id) AS active_customers,
       ROUND(100.0 * COUNT(DISTINCT a.customer_id)
             / NULLIF(cs.customers, 0), 1) AS retention_pct
FROM first_order f
JOIN activity a    ON a.customer_id = f.customer_id
JOIN cohort_size cs ON cs.cohort_month = f.cohort_month
GROUP BY f.cohort_month, month_number, cs.customers
ORDER BY f.cohort_month, month_number;
