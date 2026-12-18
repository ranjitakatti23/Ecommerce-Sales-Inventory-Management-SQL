-- =====================================================================
-- File    : 02_trigger_demo.sql
-- Purpose : Shows the triggers working, step by step, with before/after
--           results. Run the statements one section at a time, or the
--           whole file at once.
-- Run     : After 01_create_triggers.sql.
-- Clean up: The last section removes the demo order, so your sample data
--           is left exactly as it was.
-- =====================================================================

USE ecommerce_db;

-- ---------------------------------------------------------------------
-- STEP 1: Note the stock of the two products we are going to sell.
-- (Product 5 = Wireless Gaming Mouse, product 8 = Shockproof Phone Case)
-- ---------------------------------------------------------------------
SELECT product_id, product_name, stock_quantity AS stock_before
FROM Products
WHERE product_id IN (5, 8);

-- ---------------------------------------------------------------------
-- STEP 2: Create a new order for customer 20 with two products.
-- We only insert the order header and the items. The triggers will
--   (a) check the stock, (b) reduce the stock, (c) fill in the total,
--   (d) write Inventory_Log rows.
-- ---------------------------------------------------------------------
INSERT INTO Orders (customer_id, order_date, status, shipping_city)
VALUES (20, NOW(), 'Pending', 'Bengaluru');

-- LAST_INSERT_ID() gives the id MySQL just created. We keep it in a variable.
SET @demo_order_id = LAST_INSERT_ID();

INSERT INTO Order_Items (order_id, product_id, quantity, unit_price) VALUES
(@demo_order_id, 5, 2, 899.00),     -- 2 x gaming mouse
(@demo_order_id, 8, 1, 399.00);     -- 1 x phone case

-- ---------------------------------------------------------------------
-- STEP 3: Check the result. Stock went down by 2 and 1, and the order
-- total was calculated automatically: 2 x 899 + 1 x 399 = 2197.
-- ---------------------------------------------------------------------
SELECT product_id, product_name, stock_quantity AS stock_after_order
FROM Products
WHERE product_id IN (5, 8);

SELECT order_id, status, total_amount FROM Orders WHERE order_id = @demo_order_id;

SELECT log_id, product_id, change_quantity, old_stock, new_stock, reason
FROM Inventory_Log
WHERE reason LIKE CONCAT('%#', @demo_order_id, '%')
ORDER BY log_id;

-- ---------------------------------------------------------------------
-- STEP 4: The stock-check trigger blocks impossible orders.
-- The statement below is commented out because it ends with an error
-- ("Not enough stock available for this product."). Remove the -- marks
-- to try it yourself.
-- ---------------------------------------------------------------------
-- INSERT INTO Order_Items (order_id, product_id, quantity, unit_price)
-- VALUES (@demo_order_id, 2, 50, 28999.00);     -- the TV only has 4 units

-- ---------------------------------------------------------------------
-- STEP 5: Add the payment. The trigger checks that the amount equals the
-- order total, and a 'Paid' payment moves the order from Pending to Processing.
-- (A wrong amount such as 100.00 would be rejected.)
-- ---------------------------------------------------------------------
-- Read the order total into a variable first. (MySQL does not allow a trigger to
-- change a table that the same statement is reading, so we avoid INSERT ... SELECT here.)
SELECT total_amount INTO @demo_total FROM Orders WHERE order_id = @demo_order_id;

INSERT INTO Payments (order_id, payment_date, payment_method, amount, payment_status, transaction_ref)
VALUES (@demo_order_id, NOW(), 'UPI', @demo_total, 'Paid', CONCAT('TXNDEMO', @demo_order_id));

SELECT order_id, status AS status_after_payment, total_amount
FROM Orders WHERE order_id = @demo_order_id;

-- ---------------------------------------------------------------------
-- STEP 6: Cancel the order. The trigger on Orders returns the stock.
-- ---------------------------------------------------------------------
UPDATE Orders SET status = 'Cancelled' WHERE order_id = @demo_order_id;

SELECT product_id, product_name, stock_quantity AS stock_after_cancel
FROM Products
WHERE product_id IN (5, 8);

SELECT log_id, product_id, change_quantity, old_stock, new_stock, reason
FROM Inventory_Log
WHERE reason LIKE CONCAT('%#', @demo_order_id, '%')
ORDER BY log_id;

-- A cancelled order cannot be re-opened (this would raise an error):
-- UPDATE Orders SET status = 'Pending' WHERE order_id = @demo_order_id;

-- ---------------------------------------------------------------------
-- STEP 7: Clean up the demo data so reports stay unchanged.
-- Deleting the order also deletes its items and payment (ON DELETE CASCADE).
-- The stock was already restored in step 6, so nothing else is needed.
-- ---------------------------------------------------------------------
DELETE FROM Inventory_Log WHERE reason LIKE CONCAT('%#', @demo_order_id, '%');
DELETE FROM Orders WHERE order_id = @demo_order_id;

SELECT COUNT(*) AS orders_after_cleanup FROM Orders;     -- back to 60
