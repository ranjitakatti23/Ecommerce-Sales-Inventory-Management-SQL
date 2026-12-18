-- =====================================================================
-- File    : 01_create_triggers.sql
-- Purpose : Creates triggers that keep stock, totals and statuses correct
--           automatically.
-- Run     : AFTER the data has been loaded (so the sample data is not
--           changed by the triggers) and after the procedures.
--
-- What is a trigger?  A trigger is SQL that MySQL runs by itself when a
-- row is inserted, updated or deleted. BEFORE triggers can check/modify
-- data (and stop bad data); AFTER triggers react to a finished change.
-- NEW = the new row values, OLD = the old row values.
--
-- Good to know: when a row is removed by a foreign-key CASCADE (for
-- example deleting an order removes its items), MySQL does NOT fire
-- triggers. To undo an order safely, cancel it instead of deleting it.
-- =====================================================================

USE ecommerce_db;

DROP TRIGGER IF EXISTS trg_customers_before_insert;
DROP TRIGGER IF EXISTS trg_customers_before_update;
DROP TRIGGER IF EXISTS trg_items_before_insert;
DROP TRIGGER IF EXISTS trg_items_after_insert;
DROP TRIGGER IF EXISTS trg_items_after_delete;
DROP TRIGGER IF EXISTS trg_orders_before_update;
DROP TRIGGER IF EXISTS trg_orders_after_update;
DROP TRIGGER IF EXISTS trg_payments_before_insert;
DROP TRIGGER IF EXISTS trg_payments_after_insert;
DROP TRIGGER IF EXISTS trg_payments_after_update;

DELIMITER $$

-- ---------------------------------------------------------------------
-- Trigger 1 & 2: store emails in a clean format (lowercase, no spaces).
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_customers_before_insert
BEFORE INSERT ON Customers
FOR EACH ROW
BEGIN
    SET NEW.email = LOWER(TRIM(NEW.email));
END$$

CREATE TRIGGER trg_customers_before_update
BEFORE UPDATE ON Customers
FOR EACH ROW
BEGIN
    SET NEW.email = LOWER(TRIM(NEW.email));
END$$

-- ---------------------------------------------------------------------
-- Trigger 3: before an item is added to an order, make sure the product
-- is on sale and that enough stock exists. If not, stop with an error.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_items_before_insert
BEFORE INSERT ON Order_Items
FOR EACH ROW
BEGIN
    DECLARE v_stock  INT;
    DECLARE v_active TINYINT;

    SELECT stock_quantity, is_active INTO v_stock, v_active
    FROM Products WHERE product_id = NEW.product_id;

    IF v_active = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This product is no longer available.';
    END IF;
    IF v_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock available for this product.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Trigger 4: after an item is added -> reduce stock, write a log entry
-- and recalculate the order total.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_items_after_insert
AFTER INSERT ON Order_Items
FOR EACH ROW
BEGIN
    DECLARE v_old_stock INT;

    SELECT stock_quantity INTO v_old_stock FROM Products WHERE product_id = NEW.product_id;

    UPDATE Products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;

    INSERT INTO Inventory_Log (product_id, change_quantity, old_stock, new_stock, reason)
    VALUES (NEW.product_id, -NEW.quantity, v_old_stock, v_old_stock - NEW.quantity,
            CONCAT('Sold in order #', NEW.order_id));

    UPDATE Orders
    SET total_amount = (SELECT SUM(line_total) FROM Order_Items WHERE order_id = NEW.order_id)
    WHERE order_id = NEW.order_id;
END$$

-- ---------------------------------------------------------------------
-- Trigger 5: after an item is removed from an order -> put the stock back
-- (unless the order was already cancelled, because then it was restored)
-- and recalculate the order total.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_items_after_delete
AFTER DELETE ON Order_Items
FOR EACH ROW
BEGIN
    DECLARE v_old_stock INT;
    DECLARE v_status    VARCHAR(20);

    SELECT status INTO v_status FROM Orders WHERE order_id = OLD.order_id;

    IF v_status IS NOT NULL AND v_status <> 'Cancelled' THEN
        SELECT stock_quantity INTO v_old_stock FROM Products WHERE product_id = OLD.product_id;

        UPDATE Products
        SET stock_quantity = stock_quantity + OLD.quantity
        WHERE product_id = OLD.product_id;

        INSERT INTO Inventory_Log (product_id, change_quantity, old_stock, new_stock, reason)
        VALUES (OLD.product_id, OLD.quantity, v_old_stock, v_old_stock + OLD.quantity,
                CONCAT('Item removed from order #', OLD.order_id));

        UPDATE Orders
        SET total_amount = IFNULL((SELECT SUM(line_total) FROM Order_Items WHERE order_id = OLD.order_id), 0)
        WHERE order_id = OLD.order_id;
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Trigger 6: protect order statuses.
--   * A cancelled order can never be re-opened.
--   * A delivered order can never go back to an earlier status.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_orders_before_update
BEFORE UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF OLD.status = 'Cancelled' AND NEW.status <> 'Cancelled' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A cancelled order cannot be re-opened.';
    END IF;
    IF OLD.status = 'Delivered' AND NEW.status <> 'Delivered' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A delivered order cannot change status.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Trigger 7: when an order becomes 'Cancelled', return all its items to
-- stock and write a log entry for each product.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_orders_after_update
AFTER UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF NEW.status = 'Cancelled' AND OLD.status <> 'Cancelled' THEN

        -- Log first, so old_stock still shows the stock before we add units back.
        INSERT INTO Inventory_Log (product_id, change_quantity, old_stock, new_stock, reason)
        SELECT  oi.product_id,
                oi.quantity,
                pr.stock_quantity,
                pr.stock_quantity + oi.quantity,
                CONCAT('Order #', NEW.order_id, ' cancelled')
        FROM Order_Items AS oi
        INNER JOIN Products AS pr ON pr.product_id = oi.product_id
        WHERE oi.order_id = NEW.order_id;

        -- Add the cancelled quantities back to the products (multi-table UPDATE).
        UPDATE Products AS pr
        INNER JOIN Order_Items AS oi ON oi.product_id = pr.product_id
        SET pr.stock_quantity = pr.stock_quantity + oi.quantity
        WHERE oi.order_id = NEW.order_id;
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Trigger 8: a payment must match the order total exactly.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_payments_before_insert
BEFORE INSERT ON Payments
FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);

    SELECT total_amount INTO v_total FROM Orders WHERE order_id = NEW.order_id;

    IF v_total IS NOT NULL AND NEW.amount <> v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment amount must equal the order total.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- Trigger 9 & 10: when a payment becomes 'Paid', a Pending order moves
-- to 'Processing' automatically.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_payments_after_insert
AFTER INSERT ON Payments
FOR EACH ROW
BEGIN
    IF NEW.payment_status = 'Paid' THEN
        UPDATE Orders SET status = 'Processing'
        WHERE order_id = NEW.order_id AND status = 'Pending';
    END IF;
END$$

CREATE TRIGGER trg_payments_after_update
AFTER UPDATE ON Payments
FOR EACH ROW
BEGIN
    IF NEW.payment_status = 'Paid' AND OLD.payment_status <> 'Paid' THEN
        UPDATE Orders SET status = 'Processing'
        WHERE order_id = NEW.order_id AND status = 'Pending';
    END IF;
END$$

DELIMITER ;

-- Show the triggers that now exist.
SELECT  TRIGGER_NAME        AS trigger_name,
        ACTION_TIMING       AS timing,
        EVENT_MANIPULATION  AS event,
        EVENT_OBJECT_TABLE  AS on_table
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'ecommerce_db'
ORDER BY EVENT_OBJECT_TABLE, ACTION_TIMING DESC, EVENT_MANIPULATION;
