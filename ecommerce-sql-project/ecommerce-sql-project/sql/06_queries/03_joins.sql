-- =====================================================================
-- File    : 03_joins.sql
-- Purpose : Combine data from several tables with JOINs.
-- Run     : Any time after the data is loaded. These queries only READ data.
--
-- JOIN cheat sheet:
--   INNER JOIN : only rows that have a match in BOTH tables
--   LEFT JOIN  : ALL rows from the left table + matches from the right
--                (no match -> right-side columns are NULL)
--   RIGHT JOIN : ALL rows from the right table + matches from the left
--   Multi-table: chain several JOINs one after another
-- The "ON" part tells MySQL how the tables are connected (primary key = foreign key).
-- =====================================================================

USE ecommerce_db;

-- ---------------------------------------------------------------------
-- INNER JOIN
-- ---------------------------------------------------------------------

-- J1. Show every product with the name of its category.
-- Products holds category_id, Categories holds the name, so we join them.
SELECT  p.product_id,
        p.product_name,
        c.category_name,
        p.price
FROM Products AS p
INNER JOIN Categories AS c ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;

-- J2. List orders together with the customer who placed them.
SELECT  o.order_id,
        o.order_date,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.city,
        o.status,
        o.total_amount
FROM Orders AS o
INNER JOIN Customers AS c ON c.customer_id = o.customer_id
ORDER BY o.order_date DESC
LIMIT 15;

-- J3. Orders with their payment details (one payment per order).
SELECT  o.order_id,
        o.total_amount,
        p.payment_method,
        p.payment_status,
        p.payment_date
FROM Orders AS o
INNER JOIN Payments AS p ON p.order_id = o.order_id
WHERE p.payment_status <> 'Paid'          -- show only the ones that are not fully paid
ORDER BY o.order_id;

-- ---------------------------------------------------------------------
-- LEFT JOIN
-- ---------------------------------------------------------------------

-- J4. Customers who have NEVER placed an order.
-- LEFT JOIN keeps every customer. If there is no matching order, o.order_id is NULL,
-- and WHERE ... IS NULL keeps just those customers.
SELECT  c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.city,
        c.registration_date
FROM Customers AS c
LEFT JOIN Orders AS o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;

-- J5. Products that have NEVER been sold.
SELECT  p.product_id,
        p.product_name,
        p.stock_quantity
FROM Products AS p
LEFT JOIN Order_Items AS oi ON oi.product_id = p.product_id
WHERE oi.order_item_id IS NULL
ORDER BY p.product_id;

-- J6. Number of orders for EVERY customer, including customers with 0 orders.
-- COUNT(o.order_id) counts only real orders (NULLs are ignored), so unmatched customers show 0.
SELECT  c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        COUNT(o.order_id)                      AS number_of_orders
FROM Customers AS c
LEFT JOIN Orders AS o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY number_of_orders DESC, c.customer_id
LIMIT 12;

-- J7. Condition in ON vs in WHERE (a very common beginner question).
-- Putting "status <> 'Cancelled'" in the ON clause keeps customers whose orders were all cancelled.
-- Putting it in WHERE would throw those customers away. Compare the two counts:
SELECT COUNT(DISTINCT c.customer_id) AS customers_kept_with_condition_in_ON
FROM Customers AS c
LEFT JOIN Orders AS o ON o.customer_id = c.customer_id AND o.status <> 'Cancelled';

SELECT COUNT(DISTINCT c.customer_id) AS customers_kept_with_condition_in_WHERE
FROM Customers AS c
LEFT JOIN Orders AS o ON o.customer_id = c.customer_id
WHERE o.status <> 'Cancelled';

-- ---------------------------------------------------------------------
-- RIGHT JOIN  (the mirror image of LEFT JOIN)
-- ---------------------------------------------------------------------

-- J8. Same question as J5, written with RIGHT JOIN.
-- Now Products is on the RIGHT, so ALL products are kept, even those never ordered.
SELECT  p.product_id,
        p.product_name,
        oi.order_item_id
FROM Order_Items AS oi
RIGHT JOIN Products AS p ON p.product_id = oi.product_id
WHERE oi.order_item_id IS NULL
ORDER BY p.product_id;

-- J9. RIGHT JOIN with Customers on the right: how much each customer has spent,
-- including customers who never bought anything (they show NULL, which we turn into 0).
SELECT  c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        IFNULL(SUM(o.total_amount), 0)         AS total_ordered
FROM Orders AS o
RIGHT JOIN Customers AS c ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_ordered DESC, c.customer_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- MULTIPLE-TABLE JOINS
-- ---------------------------------------------------------------------

-- J10. Four tables: who bought what? (Customers -> Orders -> Order_Items -> Products)
SELECT  o.order_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        p.product_name,
        oi.quantity,
        oi.unit_price,
        oi.line_total
FROM Customers   AS c
INNER JOIN Orders      AS o  ON o.customer_id = c.customer_id
INNER JOIN Order_Items AS oi ON oi.order_id   = o.order_id
INNER JOIN Products    AS p  ON p.product_id  = oi.product_id
ORDER BY o.order_id, p.product_name
LIMIT 20;

-- J11. Six tables: a complete "receipt" for order 7
-- (customer, order, items, products, categories and payment all in one result).
SELECT  o.order_id,
        o.order_date,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.city,
        cat.category_name,
        p.product_name,
        oi.quantity,
        oi.line_total,
        pay.payment_method,
        pay.payment_status
FROM Orders AS o
INNER JOIN Customers   AS c   ON c.customer_id   = o.customer_id
INNER JOIN Order_Items AS oi  ON oi.order_id     = o.order_id
INNER JOIN Products    AS p   ON p.product_id    = oi.product_id
INNER JOIN Categories  AS cat ON cat.category_id = p.category_id
LEFT JOIN  Payments    AS pay ON pay.order_id    = o.order_id
WHERE o.order_id = 7;

-- J12. Joins + GROUP BY: revenue per category (cancelled orders excluded).
SELECT  cat.category_name,
        COUNT(DISTINCT o.order_id) AS orders,
        SUM(oi.quantity)           AS units_sold,
        SUM(oi.line_total)         AS revenue
FROM Categories AS cat
INNER JOIN Products    AS p  ON p.category_id = cat.category_id
INNER JOIN Order_Items AS oi ON oi.product_id = p.product_id
INNER JOIN Orders      AS o  ON o.order_id    = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY cat.category_name
ORDER BY revenue DESC;

-- J13. Joins across four tables with a filter: Electronics bought by customers in Bengaluru.
SELECT  CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        p.product_name,
        oi.quantity,
        o.order_date
FROM Customers   AS c
INNER JOIN Orders      AS o   ON o.customer_id   = c.customer_id
INNER JOIN Order_Items AS oi  ON oi.order_id     = o.order_id
INNER JOIN Products    AS p   ON p.product_id    = oi.product_id
INNER JOIN Categories  AS cat ON cat.category_id = p.category_id
WHERE cat.category_name = 'Electronics'
  AND c.city = 'Bengaluru'
ORDER BY o.order_date;

-- J14. SELF JOIN: a table joined to itself. Pairs of different customers living in the same city.
-- c1.customer_id < c2.customer_id avoids showing the same pair twice (A-B and B-A).
SELECT  c1.city,
        CONCAT(c1.first_name, ' ', c1.last_name) AS customer_one,
        CONCAT(c2.first_name, ' ', c2.last_name) AS customer_two
FROM Customers AS c1
INNER JOIN Customers AS c2
        ON c1.city = c2.city
       AND c1.customer_id < c2.customer_id
ORDER BY c1.city, customer_one;
