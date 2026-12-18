-- =====================================================================
-- File    : 05_subqueries.sql
-- Purpose : Subqueries = a query inside another query.
-- Run     : Any time after the data is loaded. These queries only READ data.
--
-- How to read a subquery: MySQL runs the INNER query first, then uses its
-- answer in the OUTER query.
--   Scalar subquery     -> returns ONE value (e.g. an average)
--   List subquery       -> returns a column of values, used with IN / NOT IN / ANY / ALL
--   EXISTS              -> TRUE if the inner query returns at least one row
--   Correlated subquery -> the inner query uses a column from the outer query,
--                          so it is re-evaluated for every outer row
--   Derived table       -> a subquery in the FROM clause, treated like a temporary table
-- =====================================================================

USE ecommerce_db;

-- =====================================================================
-- PART A : BEGINNER SUBQUERIES
-- =====================================================================

-- A1. Scalar subquery: products priced ABOVE the average price.
-- The inner query calculates the average; the outer query compares each product to it.
SELECT product_name, price
FROM Products
WHERE price > (SELECT AVG(price) FROM Products)
ORDER BY price DESC;

-- A2. The most expensive product (price equals the maximum price).
SELECT product_name, price
FROM Products
WHERE price = (SELECT MAX(price) FROM Products);

-- A3. Orders larger than the average order (cancelled orders ignored).
SELECT order_id, customer_id, total_amount
FROM Orders
WHERE status <> 'Cancelled'
  AND total_amount > (SELECT AVG(total_amount) FROM Orders WHERE status <> 'Cancelled')
ORDER BY total_amount DESC;

-- A4. IN with a list: customers who have placed at least one order.
SELECT customer_id, first_name, last_name, city
FROM Customers
WHERE customer_id IN (SELECT customer_id FROM Orders)
ORDER BY customer_id;

-- A5. NOT IN: products that were never ordered (compare with the LEFT JOIN version in 03_joins.sql).
SELECT product_id, product_name, stock_quantity
FROM Products
WHERE product_id NOT IN (SELECT product_id FROM Order_Items)
ORDER BY product_id;

-- A6. Products from the same category as 'Yoga Mat 6mm'.
SELECT product_name, price
FROM Products
WHERE category_id = (SELECT category_id FROM Products WHERE product_name = 'Yoga Mat 6mm')
ORDER BY product_name;

-- A7. EXISTS: customers who have at least one cancelled order.
-- SELECT 1 is just a placeholder; EXISTS only cares whether a row is found.
SELECT c.customer_id, c.first_name, c.last_name
FROM Customers AS c
WHERE EXISTS (SELECT 1
              FROM Orders AS o
              WHERE o.customer_id = c.customer_id
                AND o.status = 'Cancelled');

-- A8. Customers with NO orders at all, using NOT EXISTS.
SELECT c.customer_id, c.first_name, c.last_name, c.city
FROM Customers AS c
WHERE NOT EXISTS (SELECT 1 FROM Orders AS o WHERE o.customer_id = c.customer_id)
ORDER BY c.customer_id;

-- =====================================================================
-- PART B : INTERMEDIATE SUBQUERIES
-- =====================================================================

-- B1. Correlated subquery: products priced above the average of THEIR OWN category.
-- For each product, the inner query recalculates the average of that product's category.
SELECT p.product_name, p.category_id, p.price
FROM Products AS p
WHERE p.price > (SELECT AVG(p2.price)
                 FROM Products AS p2
                 WHERE p2.category_id = p.category_id)
ORDER BY p.category_id, p.price DESC;

-- B2. Subquery in the SELECT list: each customer with their own order count and total spent.
SELECT  c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        (SELECT COUNT(*) FROM Orders AS o
          WHERE o.customer_id = c.customer_id AND o.status <> 'Cancelled')                     AS orders_placed,
        (SELECT IFNULL(SUM(o.total_amount), 0) FROM Orders AS o
          WHERE o.customer_id = c.customer_id AND o.status <> 'Cancelled')                     AS total_spent
FROM Customers AS c
ORDER BY total_spent DESC
LIMIT 10;

-- B3. Derived table (subquery in FROM): customers who spent MORE than the average customer.
-- Step 1 (inner): total spent per customer. Step 2 (outer): compare each total to the average of those totals.
SELECT customer_id, total_spent
FROM (
        SELECT customer_id, SUM(total_amount) AS total_spent
        FROM Orders
        WHERE status <> 'Cancelled'
        GROUP BY customer_id
     ) AS spend_per_customer
WHERE total_spent > (SELECT AVG(total_spent)
                     FROM (SELECT SUM(total_amount) AS total_spent
                           FROM Orders
                           WHERE status <> 'Cancelled'
                           GROUP BY customer_id) AS t)
ORDER BY total_spent DESC;

-- B4. ALL: products that cost more than EVERY book. (ALL = greater than the biggest value in the list.)
SELECT product_name, price
FROM Products
WHERE price > ALL (SELECT p.price
                   FROM Products AS p
                   INNER JOIN Categories AS c ON c.category_id = p.category_id
                   WHERE c.category_name = 'Books')
ORDER BY price
LIMIT 10;

-- B5. ANY: products cheaper than ANY (at least one) Electronics product. Shows how ANY behaves.
SELECT product_name, price
FROM Products
WHERE price < ANY (SELECT p.price
                   FROM Products AS p
                   INNER JOIN Categories AS c ON c.category_id = p.category_id
                   WHERE c.category_name = 'Electronics')
  AND category_id <> 1
ORDER BY price DESC
LIMIT 10;

-- B6. Nested subqueries (a subquery inside a subquery):
-- customers who ever bought a product from the Electronics category.
SELECT customer_id, first_name, last_name
FROM Customers
WHERE customer_id IN (
        SELECT customer_id FROM Orders
        WHERE order_id IN (
                SELECT order_id FROM Order_Items
                WHERE product_id IN (
                        SELECT product_id FROM Products
                        WHERE category_id = (SELECT category_id FROM Categories
                                             WHERE category_name = 'Electronics'))))
ORDER BY customer_id;

-- B7. Correlated subquery with MAX: the most recent order of every customer.
SELECT o.customer_id, o.order_id, o.order_date, o.total_amount
FROM Orders AS o
WHERE o.order_date = (SELECT MAX(o2.order_date)
                      FROM Orders AS o2
                      WHERE o2.customer_id = o.customer_id)
ORDER BY o.order_date DESC
LIMIT 10;

-- B8. Products whose units sold are higher than the average units sold per product.
SELECT product_name, units_sold
FROM (
        SELECT p.product_name, SUM(oi.quantity) AS units_sold
        FROM Products AS p
        INNER JOIN Order_Items AS oi ON oi.product_id = p.product_id
        INNER JOIN Orders      AS o  ON o.order_id    = oi.order_id
        WHERE o.status <> 'Cancelled'
        GROUP BY p.product_id, p.product_name
     ) AS sales
WHERE units_sold > (SELECT AVG(s2.units_sold)
                    FROM (SELECT SUM(oi.quantity) AS units_sold
                          FROM Order_Items AS oi
                          INNER JOIN Orders AS o ON o.order_id = oi.order_id
                          WHERE o.status <> 'Cancelled'
                          GROUP BY oi.product_id) AS s2)
ORDER BY units_sold DESC;

-- B9. CTE (WITH clause): a named, readable subquery. Same idea as a derived table, but tidier.
-- Task: the top 2 best-selling products (by revenue) in each category.
-- ROW_NUMBER() numbers the products inside each category: 1 = best.
WITH product_sales AS (
    SELECT  cat.category_name,
            p.product_name,
            SUM(oi.line_total) AS revenue
    FROM Products AS p
    INNER JOIN Categories  AS cat ON cat.category_id = p.category_id
    INNER JOIN Order_Items AS oi  ON oi.product_id   = p.product_id
    INNER JOIN Orders      AS o   ON o.order_id      = oi.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY cat.category_name, p.product_id, p.product_name
),
ranked AS (
    SELECT  category_name,
            product_name,
            revenue,
            ROW_NUMBER() OVER (PARTITION BY category_name ORDER BY revenue DESC) AS rank_in_category
    FROM product_sales
)
SELECT category_name, rank_in_category, product_name, revenue
FROM ranked
WHERE rank_in_category <= 2
ORDER BY category_name, rank_in_category;
