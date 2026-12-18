-- =====================================================================
-- File    : 02_procedure_demo.sql
-- Purpose : Calls every stored procedure so you can see how they work.
-- Run     : After the views, procedures and triggers are created.
-- Clean up: The place-order section is cancelled and removed at the end,
--           and the restock is reversed, so the sample data is unchanged.
-- =====================================================================

USE ecommerce_db;

-- ---------------------------------------------------------------------
-- Reporting procedures (these only read data, so they are always safe).
-- ---------------------------------------------------------------------

-- All orders of customer 1, newest first.
CALL sp_customer_order_history(1);

-- Sales report for the first half of 2026 (two result tables).
CALL sp_sales_report('2026-01-01', '2026-06-30');

-- Month-by-month revenue for 2026, with growth compared to the previous month.
CALL sp_monthly_revenue_report(2026);

-- The 5 customers who spent the most.
CALL sp_top_customers(5);

-- Low-stock products in all categories (NULL = no category filter) ...
CALL sp_low_stock_report(NULL);
-- ... and only for category 1 (Electronics).
CALL sp_low_stock_report(1);

-- ---------------------------------------------------------------------
-- sp_restock_product : add 25 units to product 4 (Smart Watch, out of stock).
-- ---------------------------------------------------------------------
CALL sp_restock_product(4, 25);

-- ---------------------------------------------------------------------
-- sp_place_order : customer 9 buys 2 Yoga Mats (product 31) using UPI.
-- The OUT parameter @new_order_id receives the new order number.
-- ---------------------------------------------------------------------
CALL sp_place_order(9, 31, 2, 'UPI', @new_order_id);
SELECT @new_order_id AS new_order_id;

-- The order is Processing (paid by UPI) and stock was reduced automatically.
SELECT * FROM vw_order_summary WHERE order_id = @new_order_id;

-- ---------------------------------------------------------------------
-- sp_update_order_status : move the order forward to Shipped.
-- ---------------------------------------------------------------------
CALL sp_update_order_status(@new_order_id, 'Shipped');

-- ---------------------------------------------------------------------
-- sp_cancel_order : cancel it again. Stock returns and the payment is refunded.
-- ---------------------------------------------------------------------
CALL sp_cancel_order(@new_order_id);

SELECT order_id, payment_method, payment_status FROM Payments WHERE order_id = @new_order_id;

-- Procedures protect your data. Each of these would stop with a clear
-- error message (remove the -- marks to try them one at a time):
-- CALL sp_place_order(999, 31, 1, 'UPI', @x);        -- Customer not found.
-- CALL sp_place_order(9, 2, 99, 'UPI', @x);          -- Not enough stock (TV has 4 units).
-- CALL sp_update_order_status(1, 'Shipped');         -- Status can only move forward.
-- CALL sp_cancel_order(1);                           -- Delivered orders cannot be cancelled.

-- ---------------------------------------------------------------------
-- Clean up: remove the demo order and reverse the restock.
-- ---------------------------------------------------------------------
DELETE FROM Inventory_Log WHERE reason LIKE CONCAT('%#', @new_order_id, '%') OR reason = 'Restock from supplier';
DELETE FROM Orders WHERE order_id = @new_order_id;
UPDATE Products SET stock_quantity = 0 WHERE product_id = 4;      -- back to the original value

SELECT COUNT(*) AS orders_after_cleanup FROM Orders;              -- back to 60
