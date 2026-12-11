-- ============================================================
-- GUVI Project 4: Zomato Order & Restaurant Analysis
-- MySQL queries (run on TiDB Cloud / MySQL Workbench)
-- ============================================================

-- Task 1: Create database and tables
CREATE DATABASE ZomatoDB;
USE ZomatoDB;

CREATE TABLE Zomato_Restaurants (
    restaurant_id      VARCHAR(20) PRIMARY KEY,
    restaurant_name    VARCHAR(50),
    city               VARCHAR(30),
    area               VARCHAR(20),
    cuisine            VARCHAR(30),
    avg_rating         DECIMAL(10,2),
    total_ratings      INT,
    price_range        VARCHAR(10),
    delivery_available VARCHAR(5)
);

CREATE TABLE Zomato_Orders (
    order_id        VARCHAR(20) PRIMARY KEY,
    restaurant_id   VARCHAR(20),
    customer_id     VARCHAR(20),
    order_date      DATE,
    order_time      TIME,
    delivery_time   INT,
    total_cost      DECIMAL(10,2),
    item_count      INT,
    payment_method  VARCHAR(20),
    customer_rating DECIMAL(2,1)
);
-- IDs are VARCHAR because some IDs were stored in scientific notation (e.g. 2.74E+12).

-- Check row counts after loading the CSVs
SELECT COUNT(*) FROM Zomato_Restaurants;                 -- 500
SELECT COUNT(*) FROM Zomato_Orders;                      -- 15000
SELECT MIN(order_date), MAX(order_date) FROM Zomato_Orders; -- 2024-01-01 to 2024-12-28

-- Task 2a: Find duplicates
SELECT order_id, COUNT(*)
FROM Zomato_Orders
GROUP BY order_id
HAVING COUNT(*) > 1;                                     -- 0 rows

SELECT restaurant_id, COUNT(*)
FROM Zomato_Restaurants
GROUP BY restaurant_id
HAVING COUNT(*) > 1;                                     -- 0 rows

-- Task 2b: Find missing (NULL) values
SELECT COUNT(*) - COUNT(customer_rating) AS missing_rating,
       COUNT(*) - COUNT(total_cost)      AS missing_cost,
       COUNT(*) - COUNT(delivery_time)   AS missing_delivery
FROM Zomato_Orders;                                      -- 0, 0, 0

-- Task 2c: Number of restaurants per city
SELECT city, COUNT(*) AS total_restaurants
FROM Zomato_Restaurants
GROUP BY city
ORDER BY total_restaurants DESC;

-- Task 2d: Top 5 cities by number of orders
SELECT r.city, COUNT(o.order_id) AS total_orders
FROM Zomato_Orders o
JOIN Zomato_Restaurants r ON o.restaurant_id = r.restaurant_id
GROUP BY r.city
ORDER BY total_orders DESC
LIMIT 5;

-- Task 2e: Total revenue per restaurant
SELECT r.restaurant_name, SUM(o.total_cost) AS total_revenue
FROM Zomato_Orders o
JOIN Zomato_Restaurants r ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_name
ORDER BY total_revenue DESC;

-- Task 2f: Average order amount per city
SELECT r.city, ROUND(AVG(o.total_cost), 2) AS avg_order_amount
FROM Zomato_Orders o
JOIN Zomato_Restaurants r ON o.restaurant_id = r.restaurant_id
GROUP BY r.city
ORDER BY avg_order_amount DESC;

-- Task 2g: Top 5 restaurants by total sales
SELECT r.restaurant_name, r.city, SUM(o.total_cost) AS total_revenue
FROM Zomato_Orders o
JOIN Zomato_Restaurants r ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_name, r.city
ORDER BY total_revenue DESC
LIMIT 5;

-- Task 2h: Join both tables (exported to Excel: Zomato_Orders_Joined.xlsx)
SELECT o.*, r.restaurant_name, r.city, r.area, r.cuisine, r.avg_rating,
       r.total_ratings, r.price_range, r.delivery_available
FROM Zomato_Orders o
JOIN Zomato_Restaurants r ON o.restaurant_id = r.restaurant_id
ORDER BY o.order_date;
