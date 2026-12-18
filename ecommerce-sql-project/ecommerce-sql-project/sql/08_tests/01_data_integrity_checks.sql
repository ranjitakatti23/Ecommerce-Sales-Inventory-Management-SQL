-- =====================================================================
-- File    : 01_data_integrity_checks.sql
-- Purpose : A mini test-suite. Every check counts the rows that BREAK a
--           business rule. A healthy database shows 0 failures and PASS
--           on every line.
-- Run     : After the full setup (and any time later, for example after
--           you have placed or cancelled orders).
-- Read-only: this file does not change any data.
-- =====================================================================

USE ecommerce_db;

SELECT test_name, failures, IF(failures = 0, 'PASS', 'FAIL') AS result
FROM (

    -- T1. The total stored in Orders must equal the sum of its items.
    SELECT 'Order total equals sum of its items' AS test_name, COUNT(*) AS failures
    FROM Orders AS o
    WHERE o.total_amount <> IFNULL((SELECT SUM(oi.line_total) FROM Order_Items AS oi WHERE oi.order_id = o.order_id), 0)

    -- T2. Every order must contain at least one item.
    UNION ALL
    SELECT 'Every order has at least one item', COUNT(*)
    FROM Orders AS o
    WHERE NOT EXISTS (SELECT 1 FROM Order_Items AS oi WHERE oi.order_id = o.order_id)

    -- T3. Every order must have exactly one payment (the UNIQUE key guarantees "at most one").
    UNION ALL
    SELECT 'Every order has a payment', COUNT(*)
    FROM Orders AS o
    WHERE NOT EXISTS (SELECT 1 FROM Payments AS p WHERE p.order_id = o.order_id)

    -- T4. A payment amount must equal the total of its order.
    UNION ALL
    SELECT 'Payment amount equals order total', COUNT(*)
    FROM Payments AS p
    INNER JOIN Orders AS o ON o.order_id = p.order_id
    WHERE p.amount <> o.total_amount

    -- T5. Stock can never be negative.
    UNION ALL
    SELECT 'No product has negative stock', COUNT(*)
    FROM Products
    WHERE stock_quantity < 0

    -- T6. Cancelled orders must have a Refunded or Failed payment.
    UNION ALL
    SELECT 'Cancelled orders are Refunded or Failed', COUNT(*)
    FROM Orders AS o
    INNER JOIN Payments AS p ON p.order_id = o.order_id
    WHERE o.status = 'Cancelled' AND p.payment_status NOT IN ('Refunded', 'Failed')

    -- T7. Delivered orders must be Paid.
    UNION ALL
    SELECT 'Delivered orders are Paid', COUNT(*)
    FROM Orders AS o
    INNER JOIN Payments AS p ON p.order_id = o.order_id
    WHERE o.status = 'Delivered' AND p.payment_status <> 'Paid'

    -- T8. line_total must equal quantity x unit_price.
    UNION ALL
    SELECT 'Line total equals quantity x unit price', COUNT(*)
    FROM Order_Items
    WHERE line_total <> quantity * unit_price

    -- T9. A customer cannot order before registering.
    UNION ALL
    SELECT 'No order placed before customer registration', COUNT(*)
    FROM Orders AS o
    INNER JOIN Customers AS c ON c.customer_id = o.customer_id
    WHERE DATE(o.order_date) < c.registration_date

    -- T10. A payment cannot be made before its order.
    UNION ALL
    SELECT 'No payment dated before its order', COUNT(*)
    FROM Payments AS p
    INNER JOIN Orders AS o ON o.order_id = p.order_id
    WHERE p.payment_date < o.order_date

    -- T11. Selling price must never be below cost price.
    UNION ALL
    SELECT 'Selling price is not below cost price', COUNT(*)
    FROM Products
    WHERE price < cost_price

) AS checks;

-- ---------------------------------------------------------------------
-- Try to break the rules (optional, one statement at a time!).
-- Each statement below is REJECTED by MySQL. Remove the leading -- to try.
-- ---------------------------------------------------------------------
-- Not enough stock (trigger):
--   INSERT INTO Order_Items (order_id, product_id, quantity, unit_price) VALUES (1, 2, 50, 28999.00);
-- Wrong payment amount (trigger):
--   INSERT INTO Payments (order_id, payment_date, payment_method, amount, payment_status) VALUES (1, NOW(), 'UPI', 1.00, 'Paid');
-- Negative price (CHECK constraint):
--   INSERT INTO Products (product_name, sku, category_id, price, cost_price, stock_quantity, added_date) VALUES ('Bad', 'SKU-BAD', 1, -5, 0, 1, CURDATE());
-- Invalid email (CHECK constraint):
--   INSERT INTO Customers (first_name, last_name, email, phone, city, state, registration_date) VALUES ('A', 'B', 'not-an-email', '9111111111', 'X', 'Y', CURDATE());
-- Duplicate email (UNIQUE constraint):
--   UPDATE Customers SET email = 'aarav.sharma07@mail.com' WHERE customer_id = 2;
-- Delete a customer who has orders (FOREIGN KEY):
--   DELETE FROM Customers WHERE customer_id = 1;
-- Re-open a cancelled order (trigger):
--   UPDATE Orders SET status = 'Pending' WHERE status = 'Cancelled' LIMIT 1;
