-- ============================================================
-- 01_schema.sql — E-Commerce Customer Insights (Sanjay Nath)
-- PostgreSQL schema for an orders / customers / products /
-- order_items / reviews dataset. Load your own data into
-- these tables, then run the quality checks at the bottom.
-- ============================================================

DROP TABLE IF EXISTS reviews, order_items, orders, products, customers;

CREATE TABLE customers (
    customer_id  TEXT PRIMARY KEY,
    city         TEXT,
    state        TEXT
);

CREATE TABLE products (
    product_id   TEXT PRIMARY KEY,
    category     TEXT
);

CREATE TABLE orders (
    order_id               TEXT PRIMARY KEY,
    customer_id            TEXT REFERENCES customers(customer_id),
    order_status           TEXT,          -- e.g. delivered, cancelled, shipped
    purchased_at           TIMESTAMP,
    delivered_at           TIMESTAMP,     -- NULL until delivered
    estimated_delivery_at  TIMESTAMP
);

CREATE TABLE order_items (
    order_id       TEXT REFERENCES orders(order_id),
    product_id     TEXT REFERENCES products(product_id),
    price          NUMERIC(12,2),
    freight_value  NUMERIC(12,2),
    PRIMARY KEY (order_id, product_id)
);

CREATE TABLE reviews (
    review_id     TEXT PRIMARY KEY,
    order_id      TEXT REFERENCES orders(order_id),
    review_score  INTEGER CHECK (review_score BETWEEN 1 AND 5)
);

CREATE INDEX idx_orders_customer   ON orders(customer_id);
CREATE INDEX idx_orders_purchased  ON orders(purchased_at);
CREATE INDEX idx_items_order       ON order_items(order_id);
CREATE INDEX idx_reviews_order     ON reviews(order_id);

-- ---------- Data-quality checks (run after loading) ----------

-- Row counts per table
SELECT 'customers' AS table_name, COUNT(*) AS rows FROM customers
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'reviews',     COUNT(*) FROM reviews;

-- Order status mix: revenue analysis should use delivered only
SELECT order_status, COUNT(*) AS orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- Missing values that would break the analysis
SELECT
    COUNT(*) FILTER (WHERE purchased_at IS NULL)  AS missing_purchase_date,
    COUNT(*) FILTER (WHERE order_status = 'delivered'
                     AND delivered_at IS NULL)    AS delivered_without_date,
    COUNT(*) FILTER (WHERE estimated_delivery_at IS NULL) AS missing_estimate
FROM orders;

-- Duplicate order ids (should return no rows)
SELECT order_id, COUNT(*) AS copies
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Date range covered by the dataset
SELECT MIN(purchased_at) AS first_order,
       MAX(purchased_at) AS last_order
FROM orders;
