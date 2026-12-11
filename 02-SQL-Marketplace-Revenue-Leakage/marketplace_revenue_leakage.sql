-- =====================================================================
-- GUVI Project 3: Marketplace Revenue Leakage & Gap Analysis using SQL
-- Author : Naveen
-- Tool   : TiDB Cloud (MySQL compatible)
-- Data   : market_place_dataset (6 CSV files)
--
-- Assumptions used in every task:
--   1. Cancelled orders are excluded (order_status <> 'CANCELLED').
--   2. Only return_flag = 'Y' counts as a real return.
--   3. Revenue = quantity * selling_price ; Cost = quantity * cost_price.
--   4. Blank values and the 'INVALID' payment method are labelled 'UNKNOWN'.
-- =====================================================================


-- =====================================================================
-- PART A: DATABASE AND TABLES (DDL)
-- =====================================================================

CREATE DATABASE IF NOT EXISTS marketplace;
USE marketplace;

CREATE TABLE products (
  product_id    INT PRIMARY KEY,
  category      VARCHAR(50),
  sub_category  VARCHAR(50),
  brand         VARCHAR(50),
  supplier_id   INT,
  cost_price    DECIMAL(10,2),
  mrp           DECIMAL(10,2),
  weight_kg     DECIMAL(6,2),
  launch_date   DATE
);

CREATE TABLE orders (
  order_id       INT PRIMARY KEY,
  order_date     DATE,
  customer_id    INT,
  product_id     INT,
  quantity       INT,
  selling_price  DECIMAL(10,2),
  order_status   VARCHAR(20),
  payment_method VARCHAR(20),
  order_channel  VARCHAR(20),
  warehouse_id   INT
);

CREATE TABLE discounts (
  discount_id     INT PRIMARY KEY,
  order_id        INT,
  discount_amount DECIMAL(10,2),
  discount_type   VARCHAR(20),
  coupon_code     VARCHAR(20),
  is_stackable    VARCHAR(5)
);

CREATE TABLE returns (
  return_id             INT PRIMARY KEY,
  order_id              INT,
  return_flag           VARCHAR(5),
  return_reason         VARCHAR(50),
  return_initiated_date DATE,
  refund_mode           VARCHAR(30),
  refund_status         VARCHAR(20),
  customer_fault_flag   VARCHAR(5)
);

CREATE TABLE logistics_cost (
  logistics_id          INT PRIMARY KEY,
  order_id              INT,
  shipping_cost         DECIMAL(10,2),
  reverse_shipping_cost DECIMAL(10,2),
  delivery_days         INT,
  delivery_status       VARCHAR(20)
);

CREATE TABLE payment_fees (
  payment_method  VARCHAR(20) PRIMARY KEY,
  fee_percentage  DECIMAL(5,2),
  settlement_days INT
);

-- Data was loaded from the 6 CSV files with the TiDB Cloud import tool.
-- Row counts checked after import: products 1800, orders 22000,
-- discounts 9000, returns 4000, logistics_cost 13000, payment_fees 6.


-- =====================================================================
-- PART B: DATA CLEANING (DML inside transactions = ACID)
-- =====================================================================

-- B1. Blank order status and channel -> 'UNKNOWN'
START TRANSACTION;
UPDATE orders SET order_status  = 'UNKNOWN' WHERE order_status  IS NULL;
UPDATE orders SET order_channel = 'UNKNOWN' WHERE order_channel IS NULL;
COMMIT;

-- B2. 'INVALID' payment method -> 'UNKNOWN'
START TRANSACTION;
UPDATE orders SET payment_method = 'UNKNOWN' WHERE payment_method = 'INVALID';
COMMIT;

-- B3. Blank category/brand -> 'UNKNOWN'; negative cost_price is a sign typo -> ABS
START TRANSACTION;
UPDATE products SET category   = 'UNKNOWN'       WHERE category IS NULL;
UPDATE products SET brand      = 'UNKNOWN'       WHERE brand IS NULL;
UPDATE products SET cost_price = ABS(cost_price) WHERE cost_price < 0;
COMMIT;

-- B4. Negative shipping_cost is a sign typo -> ABS
START TRANSACTION;
UPDATE logistics_cost SET shipping_cost = ABS(shipping_cost) WHERE shipping_cost < 0;
COMMIT;

-- B5. Orders with quantity 0 or price 0 are not real sales: delete them
--     and their child rows first (22,000 -> 20,946 orders)
START TRANSACTION;
DELETE FROM discounts
WHERE order_id IN (SELECT order_id FROM orders WHERE quantity = 0 OR selling_price = 0);
DELETE FROM returns
WHERE order_id IN (SELECT order_id FROM orders WHERE quantity = 0 OR selling_price = 0);
DELETE FROM logistics_cost
WHERE order_id IN (SELECT order_id FROM orders WHERE quantity = 0 OR selling_price = 0);
DELETE FROM orders
WHERE quantity = 0 OR selling_price = 0;
COMMIT;


-- =====================================================================
-- PART C: RELATIONSHIPS (FOREIGN KEYS)
-- No foreign key on payment_method: 'UNKNOWN' is not in payment_fees.
-- =====================================================================

ALTER TABLE orders         ADD FOREIGN KEY (product_id) REFERENCES products(product_id);
ALTER TABLE discounts      ADD FOREIGN KEY (order_id)   REFERENCES orders(order_id);
ALTER TABLE returns        ADD FOREIGN KEY (order_id)   REFERENCES orders(order_id);
ALTER TABLE logistics_cost ADD FOREIGN KEY (order_id)   REFERENCES orders(order_id);


-- =====================================================================
-- PART D: ANALYSIS (TASKS 1 TO 15)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Task 1: Revenue vs Profit Reality
-- Result: revenue 50,626,603 | cost 23,943,941 | profit 26,682,662 (52.7%)
-- ---------------------------------------------------------------------
SELECT
  SUM(o.quantity * o.selling_price) AS total_revenue,
  SUM(o.quantity * p.cost_price)    AS total_cost,
  SUM(o.quantity * o.selling_price) - SUM(o.quantity * p.cost_price) AS total_profit
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status <> 'CANCELLED';

-- ---------------------------------------------------------------------
-- Task 2: Category-wise Sales & Profit
-- Result: Electronics top (profit 5,071,055); margins 51% to 54% everywhere
-- ---------------------------------------------------------------------
SELECT
  p.category,
  SUM(o.quantity * o.selling_price) AS total_revenue,
  SUM(o.quantity * p.cost_price)    AS total_cost,
  SUM(o.quantity * o.selling_price) - SUM(o.quantity * p.cost_price) AS total_profit,
  ROUND((SUM(o.quantity * o.selling_price) - SUM(o.quantity * p.cost_price)) * 100
        / SUM(o.quantity * o.selling_price), 1) AS profit_margin_pct
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status <> 'CANCELLED'
GROUP BY p.category
ORDER BY total_profit DESC;

-- ---------------------------------------------------------------------
-- Task 3: Loss-Making Products
-- Result: 64 products; worst product 652 (-6,031)
-- ---------------------------------------------------------------------
SELECT
  o.product_id,
  SUM(o.quantity * o.selling_price) AS total_revenue,
  SUM(o.quantity * p.cost_price)    AS total_cost,
  SUM(o.quantity * o.selling_price) - SUM(o.quantity * p.cost_price) AS total_profit,
  ROUND((SUM(o.quantity * o.selling_price) - SUM(o.quantity * p.cost_price)) * 100
        / SUM(o.quantity * o.selling_price), 1) AS profit_margin_pct
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status <> 'CANCELLED'
GROUP BY o.product_id
HAVING total_profit < 0
ORDER BY total_profit ASC;

-- ---------------------------------------------------------------------
-- Task 4: Discount Usage Overview
-- Result: 5,658 discounted orders | total discount 4,409,321
-- ---------------------------------------------------------------------
SELECT
  COUNT(DISTINCT d.order_id) AS discounted_orders,
  SUM(d.discount_amount)     AS total_discount
FROM discounts d
JOIN orders o ON o.order_id = d.order_id
WHERE o.order_status <> 'CANCELLED';

-- ---------------------------------------------------------------------
-- Task 5: Payment Method Popularity
-- Result: UNKNOWN 3,450 orders / 10,387,156 is the largest group
-- ---------------------------------------------------------------------
SELECT
  o.payment_method,
  COUNT(o.order_id)                 AS total_orders,
  SUM(o.quantity * o.selling_price) AS total_sales
FROM orders o
WHERE o.order_status <> 'CANCELLED'
GROUP BY o.payment_method
ORDER BY total_sales DESC;

-- ---------------------------------------------------------------------
-- Task 6: Discount vs Profit Gap
-- Result: avg profit Discounted 835.00 vs No discount 1,572.76 (47% less)
-- ---------------------------------------------------------------------
WITH disc AS (
  SELECT order_id, SUM(discount_amount) AS total_discount
  FROM discounts
  GROUP BY order_id
)
SELECT
  CASE WHEN d.order_id IS NULL THEN 'No discount' ELSE 'Discounted' END AS order_type,
  COUNT(*) AS total_orders,
  ROUND(AVG(o.quantity * o.selling_price
            - o.quantity * p.cost_price
            - COALESCE(d.total_discount, 0)), 2) AS avg_profit_per_order
FROM orders o
JOIN products p ON o.product_id = p.product_id
LEFT JOIN disc d ON o.order_id = d.order_id
WHERE o.order_status <> 'CANCELLED'
GROUP BY order_type;

-- ---------------------------------------------------------------------
-- Task 7: Return Impact on Revenue
-- Result: 1,015 returned orders | revenue lost 3,017,060 | profit lost 1,594,223
-- ---------------------------------------------------------------------
SELECT
  COUNT(*)                          AS returned_orders,
  SUM(o.quantity * o.selling_price) AS revenue_lost,
  SUM(o.quantity * p.cost_price)    AS cost_of_returned,
  SUM(o.quantity * o.selling_price) - SUM(o.quantity * p.cost_price) AS profit_lost
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status <> 'CANCELLED'
  AND o.order_id IN (SELECT order_id FROM returns WHERE return_flag = 'Y');

-- ---------------------------------------------------------------------
-- Task 8: Return Reason Analysis
-- Result: every reason about 5 lakh; UNKNOWN reason is top (547,191)
-- ---------------------------------------------------------------------
SELECT
  COALESCE(r.return_reason, 'UNKNOWN') AS reason,
  COUNT(*)                             AS total_returns,
  SUM(o.quantity * o.selling_price)    AS revenue_lost
FROM returns r
JOIN orders o ON r.order_id = o.order_id
WHERE r.return_flag = 'Y'
  AND o.order_status <> 'CANCELLED'
GROUP BY reason
ORDER BY revenue_lost DESC;

-- ---------------------------------------------------------------------
-- Task 9: Logistics Cost Burden (logistics > 20% of order value)
-- Result: 577 orders; worst order 13798 at 126.0%
-- ---------------------------------------------------------------------
WITH logi AS (
  SELECT order_id, SUM(shipping_cost + reverse_shipping_cost) AS logistics_total
  FROM logistics_cost
  GROUP BY order_id
)
SELECT
  o.order_id,
  o.quantity * o.selling_price AS order_value,
  l.logistics_total,
  ROUND(l.logistics_total * 100 / (o.quantity * o.selling_price), 1) AS logistics_pct
FROM orders o
JOIN logi l ON o.order_id = l.order_id
WHERE o.order_status <> 'CANCELLED'
  AND l.logistics_total > 0.2 * o.quantity * o.selling_price
ORDER BY logistics_pct DESC;

-- ---------------------------------------------------------------------
-- Task 10: Payment Fee Leakage
-- Result: COD fee 351,522.68 (highest) vs UPI 123,356.77
-- ---------------------------------------------------------------------
SELECT
  o.payment_method,
  SUM(o.quantity * o.selling_price) AS total_sales,
  ROUND(SUM(o.quantity * o.selling_price * f.fee_percentage / 100), 2) AS total_fee,
  ROUND(SUM(o.quantity * (o.selling_price - p.cost_price))
        - COALESCE(SUM(o.quantity * o.selling_price * f.fee_percentage / 100), 0), 2) AS net_profit
FROM orders o
JOIN products p ON o.product_id = p.product_id
LEFT JOIN payment_fees f ON o.payment_method = f.payment_method
WHERE o.order_status <> 'CANCELLED'
GROUP BY o.payment_method
ORDER BY total_fee DESC;

-- ---------------------------------------------------------------------
-- Task 11: Revenue Leakage Breakdown
-- 11a. Leakage for each order
-- ---------------------------------------------------------------------
WITH disc AS (
  SELECT order_id, SUM(discount_amount) AS total_discount
  FROM discounts GROUP BY order_id
),
logi AS (
  SELECT order_id, SUM(shipping_cost + reverse_shipping_cost) AS logistics_total
  FROM logistics_cost GROUP BY order_id
)
SELECT
  o.order_id,
  o.quantity * o.selling_price AS order_value,
  COALESCE(d.total_discount, 0) AS discount_loss,
  CASE WHEN o.order_id IN (SELECT order_id FROM returns WHERE return_flag = 'Y')
       THEN o.quantity * o.selling_price ELSE 0 END AS return_loss,
  COALESCE(l.logistics_total, 0) AS logistics_loss,
  ROUND(COALESCE(o.quantity * o.selling_price * f.fee_percentage / 100, 0), 2) AS fee_loss
FROM orders o
LEFT JOIN disc d ON o.order_id = d.order_id
LEFT JOIN logi l ON o.order_id = l.order_id
LEFT JOIN payment_fees f ON o.payment_method = f.payment_method
WHERE o.order_status <> 'CANCELLED'
ORDER BY discount_loss DESC;

-- 11b. Which factor causes the highest leakage overall
-- Result: discounts 4,409,321 (biggest) | returns 3,017,060 |
--         logistics 948,357 | fees 883,068.73 | total 9,257,806.73
WITH disc AS (
  SELECT order_id, SUM(discount_amount) AS total_discount
  FROM discounts GROUP BY order_id
),
logi AS (
  SELECT order_id, SUM(shipping_cost + reverse_shipping_cost) AS logistics_total
  FROM logistics_cost GROUP BY order_id
),
leak AS (
  SELECT
    o.order_id,
    COALESCE(d.total_discount, 0) AS discount_loss,
    CASE WHEN o.order_id IN (SELECT order_id FROM returns WHERE return_flag = 'Y')
         THEN o.quantity * o.selling_price ELSE 0 END AS return_loss,
    COALESCE(l.logistics_total, 0) AS logistics_loss,
    COALESCE(o.quantity * o.selling_price * f.fee_percentage / 100, 0) AS fee_loss
  FROM orders o
  LEFT JOIN disc d ON o.order_id = d.order_id
  LEFT JOIN logi l ON o.order_id = l.order_id
  LEFT JOIN payment_fees f ON o.payment_method = f.payment_method
  WHERE o.order_status <> 'CANCELLED'
)
SELECT
  SUM(discount_loss)            AS total_discount_loss,
  SUM(return_loss)              AS total_return_loss,
  SUM(logistics_loss)           AS total_logistics_loss,
  ROUND(SUM(fee_loss), 2)       AS total_fee_loss,
  ROUND(SUM(discount_loss + return_loss + logistics_loss + fee_loss), 2) AS total_leakage
FROM leak;

-- ---------------------------------------------------------------------
-- Task 12: Product Profit Ranking (window function)
-- Result: #1 product 963 (52,069) ... last product 652 (-6,031)
-- ---------------------------------------------------------------------
WITH prod AS (
  SELECT o.product_id,
         SUM(o.quantity * (o.selling_price - p.cost_price)) AS total_profit
  FROM orders o
  JOIN products p ON o.product_id = p.product_id
  WHERE o.order_status <> 'CANCELLED'
  GROUP BY o.product_id
)
SELECT
  RANK() OVER (ORDER BY total_profit DESC) AS profit_rank,
  product_id,
  total_profit
FROM prod
ORDER BY profit_rank;

-- ---------------------------------------------------------------------
-- Task 13: Category Margin Stability
-- Result: Fashion has the highest variation (std dev 62.07, worst -339%)
-- ---------------------------------------------------------------------
SELECT
  p.category,
  ROUND(AVG((o.selling_price - p.cost_price) * 100 / o.selling_price), 2)    AS avg_margin_pct,
  ROUND(STDDEV((o.selling_price - p.cost_price) * 100 / o.selling_price), 2) AS margin_stddev,
  ROUND(MIN((o.selling_price - p.cost_price) * 100 / o.selling_price), 2)    AS worst_margin,
  ROUND(MAX((o.selling_price - p.cost_price) * 100 / o.selling_price), 2)    AS best_margin
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status <> 'CANCELLED'
GROUP BY p.category
ORDER BY margin_stddev DESC;

-- ---------------------------------------------------------------------
-- Task 14: High-Risk Customers
-- Rule: at least 3 orders AND return rate > 2 x marketplace average (6.04%)
-- Result: 507 customers; top customer 2194 (3 of 3 returned = 100%)
-- ---------------------------------------------------------------------
WITH cust AS (
  SELECT o.customer_id,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN o.order_id IN (SELECT order_id FROM returns WHERE return_flag = 'Y')
             THEN 1 ELSE 0 END) AS returned_orders
  FROM orders o
  WHERE o.order_status <> 'CANCELLED'
  GROUP BY o.customer_id
)
SELECT customer_id, total_orders, returned_orders,
  ROUND(returned_orders * 100 / total_orders, 1) AS return_rate_pct
FROM cust
WHERE total_orders >= 3
  AND returned_orders / total_orders >
      2 * (SELECT SUM(returned_orders) / SUM(total_orders) FROM cust)
ORDER BY return_rate_pct DESC, total_orders DESC;

-- ---------------------------------------------------------------------
-- Task 15: Executive Profitability Summary
-- Result: sales 50,626,603 | profit 26,682,662 | discounts 4,409,321 |
--         returns loss 3,017,060 | logistics 948,357 | fees 883,068.73
-- ---------------------------------------------------------------------
WITH disc AS (
  SELECT order_id, SUM(discount_amount) AS total_discount
  FROM discounts GROUP BY order_id
),
logi AS (
  SELECT order_id, SUM(shipping_cost + reverse_shipping_cost) AS logistics_total
  FROM logistics_cost GROUP BY order_id
),
leak AS (
  SELECT o.order_id,
    o.quantity * o.selling_price AS order_value,
    o.quantity * (o.selling_price - p.cost_price) AS gross_profit,
    COALESCE(d.total_discount, 0) AS discount_loss,
    CASE WHEN o.order_id IN (SELECT order_id FROM returns WHERE return_flag = 'Y')
         THEN o.quantity * o.selling_price ELSE 0 END AS return_loss,
    COALESCE(l.logistics_total, 0) AS logistics_loss,
    COALESCE(o.quantity * o.selling_price * f.fee_percentage / 100, 0) AS fee_loss
  FROM orders o
  JOIN products p ON o.product_id = p.product_id
  LEFT JOIN disc d ON o.order_id = d.order_id
  LEFT JOIN logi l ON o.order_id = l.order_id
  LEFT JOIN payment_fees f ON o.payment_method = f.payment_method
  WHERE o.order_status <> 'CANCELLED'
)
SELECT
  SUM(order_value)        AS total_sales,
  SUM(gross_profit)       AS total_profit,
  SUM(discount_loss)      AS total_discounts,
  SUM(return_loss)        AS total_returns_loss,
  SUM(logistics_loss)     AS total_logistics_cost,
  ROUND(SUM(fee_loss), 2) AS total_payment_fees
FROM leak;

-- ============================ END OF FILE ============================
