-- =====================================================================
-- File    : 02_select_queries.sql
-- Purpose : Beginner-friendly SELECT queries on a single table.
-- Run     : Any time after the data is loaded. These queries only READ data.
-- Tip     : In MySQL Workbench, click inside a query and press
--           Ctrl + Enter to run just that one query.
-- =====================================================================

USE ecommerce_db;

-- Q1. Show everything in a table.
-- SELECT * means "all columns". LIMIT 10 stops after 10 rows.
SELECT * FROM Customers LIMIT 10;

-- Q2. Choose only the columns you need and give them friendly names (aliases).
-- AS renames a column in the result; CONCAT joins pieces of text together.
SELECT  customer_id,
        CONCAT(first_name, ' ', last_name) AS full_name,
        city,
        state
FROM Customers;

-- Q3. Filter rows with WHERE: products that cost more than Rs. 5,000.
SELECT product_name, price
FROM Products
WHERE price > 5000;

-- Q4. Combine conditions with AND / OR: Electronics (category 1) cheaper than Rs. 2,000.
-- AND needs both conditions to be true. OR needs only one.
SELECT product_name, price, stock_quantity
FROM Products
WHERE category_id = 1
  AND price < 2000;

-- Q5. BETWEEN selects a range (both ends included): orders placed in the first quarter of 2026.
SELECT order_id, customer_id, order_date, status, total_amount
FROM Orders
WHERE order_date BETWEEN '2026-01-01 00:00:00' AND '2026-03-31 23:59:59';

-- Q6. IN checks a list of values: customers living in any of these cities.
SELECT customer_id, first_name, last_name, city
FROM Customers
WHERE city IN ('Bengaluru', 'Mumbai', 'Delhi', 'Chennai');

-- Q7. LIKE searches for text patterns. % means "any characters".
-- Here: customers whose first name starts with the letter S.
SELECT first_name, last_name, email
FROM Customers
WHERE first_name LIKE 'S%';

-- Q8. LIKE with % at the start: customers who use a gmail address.
SELECT first_name, last_name, email
FROM Customers
WHERE email LIKE '%@gmail.com';

-- Q9. IS NULL finds missing values. Cash on Delivery payments have no online transaction reference.
SELECT payment_id, order_id, payment_method, amount
FROM Payments
WHERE transaction_ref IS NULL;

-- Q10. NOT / <> : orders that are NOT delivered yet and NOT cancelled.
SELECT order_id, customer_id, status, total_amount
FROM Orders
WHERE status NOT IN ('Delivered', 'Cancelled');

-- Q11. DISTINCT removes duplicates: which cities do our customers live in?
SELECT DISTINCT city
FROM Customers
ORDER BY city;

-- Q12. ORDER BY sorts results. DESC = high to low, ASC = low to high (default).
-- Sorting by two columns: first by category, then by price within each category.
SELECT category_id, product_name, price
FROM Products
ORDER BY category_id ASC, price DESC;

-- Q13. LIMIT with ORDER BY gives a "Top N" list: the 5 most expensive products.
SELECT product_name, price
FROM Products
ORDER BY price DESC
LIMIT 5;

-- Q14. Pagination: LIMIT 10 OFFSET 10 skips the first 10 rows and shows the next 10 (page 2).
SELECT product_id, product_name, price
FROM Products
ORDER BY product_id
LIMIT 10 OFFSET 10;

-- Q15. Calculated columns: profit and profit margin for every product.
-- ROUND(x, 1) keeps one decimal place.
SELECT  product_name,
        price,
        cost_price,
        price - cost_price                              AS profit_per_unit,
        ROUND((price - cost_price) / price * 100, 1)    AS margin_percent
FROM Products
ORDER BY margin_percent DESC
LIMIT 10;

-- Q16. CASE works like IF / ELSE IF: label every product with a price band.
SELECT  product_name,
        price,
        CASE
            WHEN price < 500    THEN 'Budget'
            WHEN price < 2000   THEN 'Mid-range'
            WHEN price < 10000  THEN 'Premium'
            ELSE 'Luxury'
        END AS price_band
FROM Products
ORDER BY price;

-- Q17. Date functions: pick parts of a date.
SELECT  order_id,
        order_date,
        YEAR(order_date)       AS order_year,
        MONTHNAME(order_date)  AS order_month,
        DAYNAME(order_date)    AS order_weekday
FROM Orders
ORDER BY order_date
LIMIT 10;

-- Q18. Text functions: UPPER, LENGTH, and a clean customer label.
SELECT  UPPER(last_name)                               AS surname_upper,
        LENGTH(email)                                  AS email_length,
        CONCAT(first_name, ' from ', city)             AS customer_label
FROM Customers
LIMIT 10;

-- Q19. COALESCE replaces NULL with a friendly text.
SELECT  payment_id,
        payment_method,
        COALESCE(transaction_ref, 'No online transaction') AS transaction_reference
FROM Payments
LIMIT 10;

-- Q20. Count rows: how many customers do we have?
SELECT COUNT(*) AS total_customers FROM Customers;

-- Q21. Querying a VIEW works exactly like querying a table.
SELECT order_id, customer_name, order_status, total_amount, payment_status
FROM vw_order_summary
WHERE order_status IN ('Pending', 'Processing', 'Shipped')
ORDER BY order_id;
