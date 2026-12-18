-- =====================================================================
-- File    : 01_create_procedures.sql
-- Purpose : Creates stored procedures (saved programs you run with CALL).
-- Run     : After the views.  Triggers (next folder) work together with
--           these procedures, so run the triggers file too.
--
-- What is a stored procedure?  A named block of SQL saved inside the
-- database. You run it with:  CALL procedure_name(values);
--
-- DELIMITER note: normally ';' ends a statement. A procedure body contains
-- many ';', so we temporarily change the delimiter to $$ while creating it.
-- MySQL Workbench understands the DELIMITER command inside a script.
-- =====================================================================

USE ecommerce_db;

DROP PROCEDURE IF EXISTS sp_place_order;
DROP PROCEDURE IF EXISTS sp_cancel_order;
DROP PROCEDURE IF EXISTS sp_update_order_status;
DROP PROCEDURE IF EXISTS sp_restock_product;
DROP PROCEDURE IF EXISTS sp_customer_order_history;
DROP PROCEDURE IF EXISTS sp_sales_report;
DROP PROCEDURE IF EXISTS sp_monthly_revenue_report;
DROP PROCEDURE IF EXISTS sp_top_customers;
DROP PROCEDURE IF EXISTS sp_low_stock_report;

DELIMITER $$

-- ---------------------------------------------------------------------
-- 1. sp_place_order
-- Places a one-product order for a customer, in one safe step:
--   creates the order -> adds the item -> records the payment.
-- Triggers then reduce stock and set the order total automatically.
-- If anything fails, ROLLBACK undoes everything (all-or-nothing).
-- Online payments are marked Paid; Cash on Delivery stays Pending.
-- OUT parameter p_order_id returns the new order number.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_place_order (
    IN  p_customer_id    INT,
    IN  p_product_id     INT,
    IN  p_quantity       INT,
    IN  p_payment_method VARCHAR(20),
    OUT p_order_id       INT
)
BEGIN
    DECLARE v_city    VARCHAR(50);
    DECLARE v_price   DECIMAL(10,2);
    DECLARE v_active  TINYINT;
    DECLARE v_total   DECIMAL(12,2);

    -- If any SQL error happens below, undo the work and pass the error on.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Look up the customer's city and the product's price (NULL if not found).
    SELECT city INTO v_city FROM Customers WHERE customer_id = p_customer_id;
    SELECT price, is_active INTO v_price, v_active FROM Products WHERE product_id = p_product_id;

    -- Validate the inputs and stop with a clear message if something is wrong.
    IF v_city IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Customer not found.';
    END IF;
    IF v_price IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product not found.';
    END IF;
    IF v_active = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product is no longer available.';
    END IF;
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity must be greater than zero.';
    END IF;

    START TRANSACTION;

        -- Step 1: create the order header.
        INSERT INTO Orders (customer_id, order_date, status, shipping_city)
        VALUES (p_customer_id, NOW(), 'Pending', v_city);
        SET p_order_id = LAST_INSERT_ID();

        -- Step 2: add the product. The trigger checks stock, reduces it and updates the order total.
        INSERT INTO Order_Items (order_id, product_id, quantity, unit_price)
        VALUES (p_order_id, p_product_id, p_quantity, v_price);

        -- Step 3: record the payment for the (now updated) order total.
        SELECT total_amount INTO v_total FROM Orders WHERE order_id = p_order_id;

        INSERT INTO Payments (order_id, payment_date, payment_method, amount, payment_status, transaction_ref)
        VALUES (
            p_order_id,
            NOW(),
            p_payment_method,
            v_total,
            IF(p_payment_method = 'Cash on Delivery', 'Pending', 'Paid'),
            IF(p_payment_method = 'Cash on Delivery', NULL, CONCAT('TXN', UNIX_TIMESTAMP(), p_order_id))
        );

    COMMIT;
END$$

-- ---------------------------------------------------------------------
-- 2. sp_cancel_order
-- Cancels an order that has not been delivered yet. The trigger on
-- Orders puts the stock back; here we also fix the payment status.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancel_order (IN p_order_id INT)
BEGIN
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT status INTO v_status FROM Orders WHERE order_id = p_order_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order not found.';
    END IF;
    IF v_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order is already cancelled.';
    END IF;
    IF v_status = 'Delivered' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Delivered orders cannot be cancelled.';
    END IF;

    START TRANSACTION;
        UPDATE Orders SET status = 'Cancelled' WHERE order_id = p_order_id;   -- trigger restores stock

        -- Paid money is refunded; unpaid payments are marked Failed.
        UPDATE Payments
        SET payment_status = CASE payment_status
                                 WHEN 'Paid'    THEN 'Refunded'
                                 WHEN 'Pending' THEN 'Failed'
                                 ELSE payment_status
                             END
        WHERE order_id = p_order_id;
    COMMIT;

    SELECT CONCAT('Order ', p_order_id, ' cancelled and stock restored.') AS result;
END$$

-- ---------------------------------------------------------------------
-- 3. sp_update_order_status
-- Moves an order forward: Pending -> Processing -> Shipped -> Delivered.
-- Going backwards is not allowed. When a Cash on Delivery order is
-- delivered, its payment is marked Paid.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_update_order_status (IN p_order_id INT, IN p_new_status VARCHAR(20))
BEGIN
    DECLARE v_old_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT status INTO v_old_status FROM Orders WHERE order_id = p_order_id;

    IF v_old_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order not found.';
    END IF;
    IF p_new_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use sp_cancel_order to cancel an order.';
    END IF;
    IF p_new_status NOT IN ('Pending','Processing','Shipped','Delivered') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid status.';
    END IF;
    IF v_old_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cancelled orders cannot be changed.';
    END IF;
    -- FIELD() gives the position of a value in a list, so we can compare the order of steps.
    IF FIELD(p_new_status, 'Pending','Processing','Shipped','Delivered')
       <= FIELD(v_old_status, 'Pending','Processing','Shipped','Delivered') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status can only move forward.';
    END IF;

    START TRANSACTION;
        UPDATE Orders SET status = p_new_status WHERE order_id = p_order_id;

        IF p_new_status = 'Delivered' THEN
            UPDATE Payments
            SET payment_status = 'Paid'
            WHERE order_id = p_order_id AND payment_method = 'Cash on Delivery' AND payment_status = 'Pending';
        END IF;
    COMMIT;

    SELECT CONCAT('Order ', p_order_id, ' moved from ', v_old_status, ' to ', p_new_status, '.') AS result;
END$$

-- ---------------------------------------------------------------------
-- 4. sp_restock_product
-- Adds newly received units to a product's stock and writes a log entry.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_restock_product (IN p_product_id INT, IN p_quantity INT)
BEGIN
    DECLARE v_old_stock INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT stock_quantity INTO v_old_stock FROM Products WHERE product_id = p_product_id;

    IF v_old_stock IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product not found.';
    END IF;
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Restock quantity must be greater than zero.';
    END IF;

    START TRANSACTION;
        UPDATE Products SET stock_quantity = stock_quantity + p_quantity WHERE product_id = p_product_id;

        INSERT INTO Inventory_Log (product_id, change_quantity, old_stock, new_stock, reason)
        VALUES (p_product_id, p_quantity, v_old_stock, v_old_stock + p_quantity, 'Restock from supplier');
    COMMIT;

    SELECT product_id, product_name, stock_quantity AS new_stock_quantity
    FROM Products WHERE product_id = p_product_id;
END$$

-- ---------------------------------------------------------------------
-- 5. sp_customer_order_history
-- Shows every order of one customer, newest first.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_customer_order_history (IN p_customer_id INT)
BEGIN
    SELECT  o.order_id,
            o.order_date,
            o.status,
            COUNT(oi.order_item_id)  AS items_in_order,
            o.total_amount,
            pay.payment_method,
            pay.payment_status
    FROM Orders AS o
    LEFT JOIN Order_Items AS oi  ON oi.order_id = o.order_id
    LEFT JOIN Payments    AS pay ON pay.order_id = o.order_id
    WHERE o.customer_id = p_customer_id
    GROUP BY o.order_id, o.order_date, o.status, o.total_amount, pay.payment_method, pay.payment_status
    ORDER BY o.order_date DESC;
END$$

-- ---------------------------------------------------------------------
-- 6. sp_sales_report
-- Sales report for any date range. Returns two result tables:
--   (1) overall totals   (2) sales split by category.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_sales_report (IN p_start_date DATE, IN p_end_date DATE)
BEGIN
    IF p_start_date IS NULL OR p_end_date IS NULL OR p_start_date > p_end_date THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Please give a valid date range (start date <= end date).';
    END IF;

    -- Result 1: overall numbers for the period.
    SELECT  p_start_date                         AS from_date,
            p_end_date                           AS to_date,
            COUNT(*)                             AS total_orders,
            IFNULL(SUM(total_amount), 0)         AS total_revenue,
            IFNULL(ROUND(AVG(total_amount), 2), 0) AS avg_order_value
    FROM Orders
    WHERE status <> 'Cancelled'
      AND DATE(order_date) BETWEEN p_start_date AND p_end_date;

    -- Result 2: the same period split by category.
    SELECT  category_name,
            SUM(quantity)   AS units_sold,
            SUM(line_total) AS revenue,
            SUM(profit)     AS profit
    FROM vw_order_item_details
    WHERE order_status <> 'Cancelled'
      AND DATE(order_date) BETWEEN p_start_date AND p_end_date
    GROUP BY category_name
    ORDER BY revenue DESC;
END$$

-- ---------------------------------------------------------------------
-- 7. sp_monthly_revenue_report
-- Month-by-month revenue for one year, with the change compared to the
-- previous month. LAG() looks at the previous row of the result.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_monthly_revenue_report (IN p_year INT)
BEGIN
    SELECT  month_name,
            total_orders,
            revenue,
            previous_month_revenue,
            ROUND((revenue - previous_month_revenue) / previous_month_revenue * 100, 1) AS growth_percent
    FROM (
        SELECT  MONTH(order_date)                              AS month_number,
                MONTHNAME(MIN(order_date))                     AS month_name,
                COUNT(*)                                       AS total_orders,
                SUM(total_amount)                              AS revenue,
                LAG(SUM(total_amount)) OVER (ORDER BY MONTH(order_date)) AS previous_month_revenue
        FROM Orders
        WHERE status <> 'Cancelled' AND YEAR(order_date) = p_year
        GROUP BY MONTH(order_date)
    ) AS monthly
    ORDER BY month_number;
END$$

-- ---------------------------------------------------------------------
-- 8. sp_top_customers
-- The customers who spent the most. p_limit = how many to show.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_top_customers (IN p_limit INT)
BEGIN
    SELECT  customer_id,
            customer_name,
            city,
            total_orders,
            total_spent,
            ROUND(total_spent / total_orders, 2) AS avg_order_value
    FROM vw_customer_summary
    WHERE total_orders > 0
    ORDER BY total_spent DESC
    LIMIT p_limit;
END$$

-- ---------------------------------------------------------------------
-- 9. sp_low_stock_report
-- Low-stock products. Pass a category_id to filter, or NULL for all.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_low_stock_report (IN p_category_id INT)
BEGIN
    SELECT  lsp.product_id,
            lsp.product_name,
            lsp.category_name,
            lsp.stock_quantity,
            lsp.reorder_level,
            lsp.suggested_reorder_qty,
            lsp.stock_status
    FROM vw_low_stock_products AS lsp
    INNER JOIN Products AS pr ON pr.product_id = lsp.product_id
    WHERE p_category_id IS NULL OR pr.category_id = p_category_id
    ORDER BY lsp.stock_quantity ASC, lsp.product_name;
END$$

DELIMITER ;

-- Show the procedures that now exist.
SELECT ROUTINE_NAME AS procedure_name, CREATED AS created_on
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'ecommerce_db' AND ROUTINE_TYPE = 'PROCEDURE'
ORDER BY ROUTINE_NAME;
