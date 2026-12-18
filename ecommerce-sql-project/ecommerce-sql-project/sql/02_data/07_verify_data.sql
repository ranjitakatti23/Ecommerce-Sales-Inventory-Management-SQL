-- =====================================================================
-- File    : 07_verify_data.sql
-- Purpose : Checks that all sample data loaded correctly.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- Row count of every table. Expected: 8, 40, 40, 60, 110, 60.
SELECT 'Categories'  AS table_name, COUNT(*) AS total_rows FROM Categories
UNION ALL SELECT 'Customers',   COUNT(*) FROM Customers
UNION ALL SELECT 'Products',    COUNT(*) FROM Products
UNION ALL SELECT 'Orders',      COUNT(*) FROM Orders
UNION ALL SELECT 'Order_Items', COUNT(*) FROM Order_Items
UNION ALL SELECT 'Payments',    COUNT(*) FROM Payments;

-- Consistency check: every order's stored total must equal the sum of its items.
-- This should return ZERO rows. Any row shown here would mean a mismatch.
SELECT o.order_id, o.total_amount, SUM(oi.line_total) AS items_total
FROM Orders AS o
INNER JOIN Order_Items AS oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.total_amount
HAVING o.total_amount <> SUM(oi.line_total);

-- Consistency check: every payment amount must equal its order total. Should return ZERO rows.
SELECT p.payment_id, p.amount, o.total_amount
FROM Payments AS p
INNER JOIN Orders AS o ON o.order_id = p.order_id
WHERE p.amount <> o.total_amount;
