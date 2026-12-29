# E-Commerce Customer Insights — SQL & Dashboard Project

**Author:** Sanjay Nath
BTech AI & Data Science (2027), Meenakshi College of Engineering, Chennai
LinkedIn: https://www.linkedin.com/in/sanjay-nath-188407383/ · GitHub: https://github.com/Sanjaynath4229

A hands-on data analytics practice project: design a small e-commerce
database, answer business questions with SQL (PostgreSQL), and plan a
Power BI dashboard on top of the query results.

> This is a learning project blueprint. The schema and queries are written
> to run on any e-commerce orders dataset you load yourself (for example a
> public Kaggle e-commerce dataset mapped to the table layout below).
> No results are claimed here — run the queries on your data and record
> your own findings.

## Business questions

1. How are revenue and orders trending month over month?
2. Which product categories drive revenue, and which get poor reviews?
3. Does late delivery hurt customer review scores?
4. Who are our best customers? (RFM segmentation)
5. Do customers come back? (cohort retention)
6. Where are customers located, and does region affect delivery time?

## Project structure

```
ecommerce-customer-insights/
├── README.md
└── sql/
    ├── 01_schema.sql            -- tables + data-quality checks
    ├── 02_kpis.sql              -- headline KPIs and monthly trend
    ├── 03_rfm_cohort.sql        -- RFM segmentation + cohort retention
    └── 04_delivery_category.sql -- delivery vs reviews, category analysis
```

## Schema

| Table | Grain | Key columns |
|---|---|---|
| `customers` | one row per customer | customer_id, city, state |
| `products` | one row per product | product_id, category |
| `orders` | one row per order | order_id, customer_id, order_status, purchased_at, delivered_at, estimated_delivery_at |
| `order_items` | one row per item in an order | order_id, product_id, price, freight_value |
| `reviews` | one row per review | review_id, order_id, review_score |

## How to run

1. Create a PostgreSQL database and run `sql/01_schema.sql`.
2. Load your dataset into the five tables (map your source columns to the
   names above; keep only delivered orders for revenue analysis).
3. Run the quality checks at the end of `01_schema.sql` before trusting
   any number.
4. Run `02`, `03`, `04` in order. Save each result set.
5. Connect Power BI to PostgreSQL (or export CSVs) and build the four
   dashboard pages described in the PDF guide: Overview, Categories,
   Delivery & Reviews, Customers (RFM + cohort).

## KPI definitions

- **Revenue** = sum of item price on delivered orders (freight excluded).
- **AOV** = revenue / number of delivered orders.
- **Repeat rate** = customers with 2+ delivered orders / all customers.
- **Late delivery** = delivered_at after estimated_delivery_at.
- **Review score** = average of review_score (1–5).

## Limitations

- Results depend entirely on the dataset you load; check date range,
  missing reviews, and cancelled orders first.
- Correlation (late delivery vs low score) is not proof of causation.
- RFM scores are relative to your dataset, not absolute benchmarks.

## Future work

- Add a Python notebook (pandas) to reproduce the SQL results.
- Forecast monthly revenue; add seller and payment analysis.
- Automate refresh with a scheduled SQL → Power BI pipeline.
