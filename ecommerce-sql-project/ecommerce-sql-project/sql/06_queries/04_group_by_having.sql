-- =====================================================================
-- File    : 04_group_by_having.sql
-- Purpose : Summarise data with aggregate functions, GROUP BY, HAVING
--           and ORDER BY.
-- Run     : Any time after the data is loaded. These queries only READ data.
--
-- Aggregate functions:  COUNT (how many)  SUM (total)  AVG (average)
--                       MIN (smallest)    MAX (largest)
-- GROUP BY  : makes one result row per group (e.g. one per city)
-- WHERE     : filters rows BEFORE grouping
-- HAVING    : filters groups AFTER grouping (can use COUNT, SUM, ...)
-- Business rule: revenue ignores 'Cancelled' orders.
-- =====================================================================

USE ecommerce_db;

-- G1. Basic aggregates on the whole table: one summary row.
SELECT  COUNT(*)                   AS total_orders,
        SUM(total_amount)          AS total_revenue,
        ROUND(AVG(total_amount),2) AS average_order_value,
        MIN(total_amount)          AS smallest_order,
        MAX(total_amount)          AS largest_order
FROM Orders
WHERE status <> 'Cancelled';

-- G2. GROUP BY: how many orders and how much money per order status?
SELECT  status,
        COUNT(*)          AS number_of_orders,
        SUM(total_amount) AS total_value
FROM Orders
GROUP BY status
ORDER BY number_of_orders DESC;

-- G3. Products per category with price statistics.
SELECT  c.category_name,
        COUNT(p.product_id)        AS number_of_products,
        ROUND(AVG(p.price), 2)     AS average_price,
        MIN(p.price)               AS cheapest,
        MAX(p.price)               AS most_expensive
FROM Categories AS c
INNER JOIN Products AS p ON p.category_id = c.category_id
GROUP BY c.category_name
ORDER BY average_price DESC;

-- G4. Customers per city, largest cities first.
SELECT  city,
        COUNT(*) AS number_of_customers
FROM Customers
GROUP BY city
ORDER BY number_of_customers DESC, city;

-- G5. HAVING: keep only the cities that have 2 or more customers.
-- We cannot use WHERE here, because COUNT(*) only exists after grouping.
SELECT  city,
        COUNT(*) AS number_of_customers
FROM Customers
GROUP BY city
HAVING COUNT(*) >= 2
ORDER BY number_of_customers DESC, city;

-- G6. Monthly revenue, keeping only months above Rs. 30,000.
SELECT  DATE_FORMAT(order_date, '%Y-%m') AS revenue_month,
        COUNT(*)                         AS total_orders,
        SUM(total_amount)                AS revenue
FROM Orders
WHERE status <> 'Cancelled'
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
HAVING SUM(total_amount) > 30000
ORDER BY revenue_month;

-- G7. WHERE and HAVING together:
-- WHERE removes cancelled orders first; HAVING then keeps customers with 3 or more orders.
SELECT  customer_id,
        COUNT(*)          AS number_of_orders,
        SUM(total_amount) AS total_spent
FROM Orders
WHERE status <> 'Cancelled'
GROUP BY customer_id
HAVING COUNT(*) >= 3
ORDER BY total_spent DESC;

-- G8. Best-selling products by units sold (top 10).
SELECT  p.product_name,
        SUM(oi.quantity)   AS units_sold,
        SUM(oi.line_total) AS revenue
FROM Order_Items AS oi
INNER JOIN Products AS p ON p.product_id = oi.product_id
INNER JOIN Orders   AS o ON o.order_id   = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY p.product_id, p.product_name
ORDER BY units_sold DESC, revenue DESC
LIMIT 10;

-- G9. Payment methods: how popular is each and how much money moved through it?
SELECT  payment_method,
        COUNT(*)                AS number_of_payments,
        SUM(amount)             AS total_amount,
        ROUND(AVG(amount), 2)   AS average_payment
FROM Payments
GROUP BY payment_method
ORDER BY total_amount DESC;

-- G10. Payment status overview, with the share of each status in percent.
-- The subquery (SELECT COUNT(*) FROM Payments) gives the grand total to divide by.
SELECT  payment_status,
        COUNT(*) AS number_of_payments,
        ROUND(COUNT(*) * 100 / (SELECT COUNT(*) FROM Payments), 1) AS percent_of_all
FROM Payments
GROUP BY payment_status
ORDER BY number_of_payments DESC;

-- G11. COUNT(DISTINCT ...) counts each value once: how many different customers ordered each month?
SELECT  DATE_FORMAT(order_date, '%Y-%m')  AS order_month,
        COUNT(DISTINCT customer_id)       AS different_customers,
        COUNT(*)                          AS orders
FROM Orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY order_month;

-- G12. Average number of items per order and average units per item line.
SELECT  ROUND(COUNT(*) / COUNT(DISTINCT order_id), 2) AS avg_items_per_order,
        ROUND(AVG(quantity), 2)                       AS avg_quantity_per_item
FROM Order_Items;

-- G13. Stock value of each category (stock x cost price). HAVING keeps categories worth over Rs. 100,000.
SELECT  c.category_name,
        SUM(p.stock_quantity)                AS units_in_stock,
        SUM(p.stock_quantity * p.cost_price) AS stock_value
FROM Products AS p
INNER JOIN Categories AS c ON c.category_id = p.category_id
GROUP BY c.category_name
HAVING SUM(p.stock_quantity * p.cost_price) > 100000
ORDER BY stock_value DESC;

-- G14. GROUP_CONCAT joins the values of a group into one text: products in each category.
SELECT  c.category_name,
        COUNT(*)                                          AS products,
        GROUP_CONCAT(p.product_name ORDER BY p.product_name SEPARATOR ' | ') AS product_list
FROM Categories AS c
INNER JOIN Products AS p ON p.category_id = c.category_id
GROUP BY c.category_name
ORDER BY c.category_name;

-- G15. WITH ROLLUP adds a grand-total row at the bottom (NULL in the category column).
SELECT  IFNULL(category_name, 'ALL CATEGORIES') AS category_name,
        SUM(quantity)                           AS units_sold,
        SUM(line_total)                         AS revenue
FROM vw_order_item_details
WHERE order_status <> 'Cancelled'
GROUP BY category_name WITH ROLLUP;
