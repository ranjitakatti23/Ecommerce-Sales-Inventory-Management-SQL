-- =====================================================================
-- File    : 01_crud_operations.sql
-- Purpose : Learn CRUD = Create (INSERT), Read (SELECT), Update, Delete.
-- Run     : After the triggers are created (the triggers keep stock and
--           totals correct while we practise).
-- Safe to run: every row we add is TEST data and is removed again in
--           Part 3, so your sample data ends up exactly as it started.
--
-- IMPORTANT for MySQL Workbench beginners:
--   Workbench has "Safe Updates" mode ON by default. It blocks UPDATE and
--   DELETE statements that do not use a key column in WHERE (error 1175).
--   We switch it off for this session on the next line, and back on at the end.
-- =====================================================================

USE ecommerce_db;
SET SQL_SAFE_UPDATES = 0;

-- =====================================================================
-- PART 1 : INSERT  (add new rows)
-- =====================================================================

-- Q1.1  Insert ONE customer.
-- We name the columns, then give the values in the same order.
-- customer_id is AUTO_INCREMENT so MySQL picks the next number.
-- The email is typed with capital letters on purpose: a trigger converts it to lowercase.
INSERT INTO Customers (first_name, last_name, email, phone, city, state, registration_date)
VALUES ('Aisha', 'Rahman', 'Aisha.Rahman@TestMail.example', '9000000001', 'Bengaluru', 'Karnataka', CURDATE());

-- LAST_INSERT_ID() returns the id that was just generated. We save it in a variable.
SET @test_customer_id = LAST_INSERT_ID();

SELECT * FROM Customers WHERE customer_id = @test_customer_id;

-- Q1.2  Insert SEVERAL customers with a single INSERT (one list of value groups).
INSERT INTO Customers (first_name, last_name, email, phone, city, state, registration_date) VALUES
('Test', 'UserOne', 'test.one@testmail.example', '9000000002', 'Mysuru', 'Karnataka', CURDATE()),
('Test', 'UserTwo', 'test.two@testmail.example', '9000000003', 'Hubballi', 'Karnataka', CURDATE());

SELECT customer_id, first_name, last_name, email FROM Customers WHERE email LIKE '%@testmail.example';

-- Q1.3  Insert a new category and then a product that belongs to it.
INSERT INTO Categories (category_name, description)
VALUES ('Toys & Games', 'Board games, puzzles and building sets');

-- The category_id is looked up with a small subquery, so we do not have to remember the number.
INSERT INTO Products (product_name, sku, category_id, price, cost_price, stock_quantity, reorder_level, added_date)
VALUES ('Building Blocks Set (500 pcs)', 'SKU-TEST-001',
        (SELECT category_id FROM Categories WHERE category_name = 'Toys & Games'),
        1299.00, 700.00, 40, 10, CURDATE());
SET @test_product_id = LAST_INSERT_ID();

-- Q1.4  INSERT ... SELECT : fill a table with the result of a query.
-- A TEMPORARY table lives only in your current session and disappears afterwards.
CREATE TEMPORARY TABLE Price_Snapshot (
    product_id    INT,
    price         DECIMAL(10,2),
    snapshot_date DATE
);

INSERT INTO Price_Snapshot (product_id, price, snapshot_date)
SELECT product_id, price, CURDATE()
FROM Products
WHERE price > 10000;                       -- only the premium products

SELECT * FROM Price_Snapshot;
DROP TEMPORARY TABLE Price_Snapshot;

-- Q1.5  Insert a complete order for our test customer: order -> items -> payment.
INSERT INTO Orders (customer_id, order_date, status, shipping_city)
VALUES (@test_customer_id, NOW(), 'Pending', 'Bengaluru');
SET @test_order_id = LAST_INSERT_ID();

-- Two products in one order. Product 26 is "The Complete SQL Handbook" (599.00).
-- The triggers reduce stock and fill in the order total for us.
INSERT INTO Order_Items (order_id, product_id, quantity, unit_price) VALUES
(@test_order_id, 26,               1,  599.00),
(@test_order_id, @test_product_id, 2, 1299.00);

SELECT order_id, status, total_amount FROM Orders WHERE order_id = @test_order_id;   -- 599 + 2 x 1299 = 3197

-- The payment amount must equal the order total (a trigger checks this).
SELECT total_amount INTO @test_total FROM Orders WHERE order_id = @test_order_id;

INSERT INTO Payments (order_id, payment_date, payment_method, amount, payment_status, transaction_ref)
VALUES (@test_order_id, NOW(), 'Cash on Delivery', @test_total, 'Pending', NULL);

-- =====================================================================
-- PART 2 : UPDATE  (change existing rows)
-- Golden rule: ALWAYS use WHERE, otherwise EVERY row is changed!
-- =====================================================================

-- Q2.1  Update one row: the test customer moves to a new city and phone number.
UPDATE Customers
SET city = 'Mysuru', phone = '9000000099'
WHERE customer_id = @test_customer_id;

SELECT customer_id, city, phone FROM Customers WHERE customer_id = @test_customer_id;

-- Q2.2  Update using a calculation: raise the test product's price by 100 and add 20 units of stock.
UPDATE Products
SET price = price + 100,
    stock_quantity = stock_quantity + 20
WHERE product_id = @test_product_id;

SELECT product_id, product_name, price, stock_quantity FROM Products WHERE product_id = @test_product_id;

-- Q2.3  Update MANY rows safely using a transaction.
-- START TRANSACTION lets us look at the result and then undo it with ROLLBACK.
-- (COMMIT would make it permanent.) We ROLLBACK because this is only a demo.
START TRANSACTION;

SELECT product_name, price AS old_price
FROM Products
WHERE category_id = (SELECT category_id FROM Categories WHERE category_name = 'Sports & Fitness');

-- 10% discount on every Sports & Fitness product.
UPDATE Products
SET price = ROUND(price * 0.90, 2)
WHERE category_id = (SELECT category_id FROM Categories WHERE category_name = 'Sports & Fitness');

SELECT product_name, price AS discounted_price
FROM Products
WHERE category_id = (SELECT category_id FROM Categories WHERE category_name = 'Sports & Fitness');

ROLLBACK;     -- undo the discount

SELECT product_name, price AS price_after_rollback
FROM Products
WHERE category_id = (SELECT category_id FROM Categories WHERE category_name = 'Sports & Fitness');

-- Q2.4  UPDATE with a JOIN: add 10 units to every low-stock Electronics product (undone with ROLLBACK).
START TRANSACTION;

UPDATE Products AS p
INNER JOIN Categories AS c ON c.category_id = p.category_id
SET p.stock_quantity = p.stock_quantity + 10
WHERE c.category_name = 'Electronics'
  AND p.stock_quantity <= p.reorder_level;

SELECT product_name, stock_quantity FROM Products
WHERE category_id = (SELECT category_id FROM Categories WHERE category_name = 'Electronics');

ROLLBACK;

-- Q2.5  Move the test order through its life: Pending -> Shipped -> Delivered,
-- and mark the cash payment as Paid when the customer pays the delivery person.
UPDATE Orders   SET status = 'Shipped'   WHERE order_id = @test_order_id;
UPDATE Orders   SET status = 'Delivered' WHERE order_id = @test_order_id;
UPDATE Payments SET payment_status = 'Paid' WHERE order_id = @test_order_id;

SELECT o.order_id, o.status, p.payment_status
FROM Orders AS o
INNER JOIN Payments AS p ON p.order_id = o.order_id
WHERE o.order_id = @test_order_id;

-- =====================================================================
-- PART 3 : DELETE  (remove rows)
-- Golden rule: ALWAYS use WHERE, otherwise ALL rows are deleted!
-- Here we remove all the test data created above.
-- =====================================================================

-- Q3.1  Delete rows that match a pattern: the two extra test customers.
DELETE FROM Customers
WHERE email LIKE '%@testmail.example'
  AND customer_id <> @test_customer_id;

-- Q3.2  Remove the test order. We delete its items first, so the trigger
-- puts the stock back. (If we deleted the order directly, MySQL would remove
-- the items through ON DELETE CASCADE but would NOT run the triggers.)
DELETE FROM Order_Items WHERE order_id = @test_order_id;

-- Deleting the order also deletes its payment automatically (ON DELETE CASCADE).
DELETE FROM Orders WHERE order_id = @test_order_id;

-- Clean the log rows that the triggers created for the test order.
DELETE FROM Inventory_Log WHERE reason LIKE CONCAT('%#', @test_order_id, '%');

-- Q3.3  Delete the test product, test category and the last test customer.
DELETE FROM Products   WHERE product_id = @test_product_id;
DELETE FROM Categories WHERE category_name = 'Toys & Games';
DELETE FROM Customers  WHERE customer_id = @test_customer_id;

-- Foreign keys protect real data. The next statement would FAIL with
-- "Cannot delete or update a parent row" because customer 1 has orders.
-- Remove the -- marks to see the protection in action:
-- DELETE FROM Customers WHERE customer_id = 1;

-- Tidy up: make the auto-numbering continue from the original values.
ALTER TABLE Customers   AUTO_INCREMENT = 41;
ALTER TABLE Categories  AUTO_INCREMENT = 9;
ALTER TABLE Products    AUTO_INCREMENT = 41;
ALTER TABLE Orders      AUTO_INCREMENT = 61;
ALTER TABLE Order_Items AUTO_INCREMENT = 111;
ALTER TABLE Payments    AUTO_INCREMENT = 61;
ALTER TABLE Inventory_Log AUTO_INCREMENT = 1;

SET SQL_SAFE_UPDATES = 1;

-- Final check: the row counts are back to the original 8, 40, 40, 60, 110, 60.
SELECT 'Categories'  AS table_name, COUNT(*) AS total_rows FROM Categories
UNION ALL SELECT 'Customers',   COUNT(*) FROM Customers
UNION ALL SELECT 'Products',    COUNT(*) FROM Products
UNION ALL SELECT 'Orders',      COUNT(*) FROM Orders
UNION ALL SELECT 'Order_Items', COUNT(*) FROM Order_Items
UNION ALL SELECT 'Payments',    COUNT(*) FROM Payments;
