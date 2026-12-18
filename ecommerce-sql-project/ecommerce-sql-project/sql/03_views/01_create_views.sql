-- =====================================================================
-- File    : 01_create_views.sql
-- Purpose : Creates reusable views (saved SELECT queries).
-- Run     : After the data is loaded.
--
-- What is a view?  A view is a saved SELECT query with a name. You can
-- query it like a table (SELECT * FROM vw_order_summary), but it always
-- shows fresh data because it re-runs the saved query each time.
--
-- Business rule used in every sales/revenue view:
--   Sales and revenue count every order whose status is NOT 'Cancelled'.
-- =====================================================================

USE ecommerce_db;

-- ---------------------------------------------------------------------
-- View 1: vw_order_summary
-- One row per order with the customer name and payment information.
-- LEFT JOIN on Payments keeps orders even if no payment exists yet.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT  o.order_id,
        o.order_date,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.city                                  AS customer_city,
        o.status                                AS order_status,
        o.total_amount,
        p.payment_method,
        p.payment_status
FROM Orders AS o
INNER JOIN Customers AS c ON c.customer_id = o.customer_id
LEFT JOIN  Payments  AS p ON p.order_id    = o.order_id;

-- ---------------------------------------------------------------------
-- View 2: vw_order_item_details
-- One row per product inside an order, with category, revenue and profit.
-- profit = (selling price - cost price) x quantity
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_order_item_details AS
SELECT  oi.order_item_id,
        o.order_id,
        o.order_date,
        o.status                                AS order_status,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        pr.product_id,
        pr.product_name,
        cat.category_name,
        oi.quantity,
        oi.unit_price,
        oi.line_total,
        (oi.unit_price - pr.cost_price) * oi.quantity AS profit
FROM Order_Items AS oi
INNER JOIN Orders     AS o   ON o.order_id     = oi.order_id
INNER JOIN Customers  AS c   ON c.customer_id  = o.customer_id
INNER JOIN Products   AS pr  ON pr.product_id  = oi.product_id
INNER JOIN Categories AS cat ON cat.category_id = pr.category_id;

-- ---------------------------------------------------------------------
-- View 3: vw_product_inventory
-- Current stock of every product with an easy-to-read stock status.
-- stock_value = money tied up in stock (units x cost price).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_product_inventory AS
SELECT  pr.product_id,
        pr.product_name,
        pr.sku,
        cat.category_name,
        pr.price,
        pr.stock_quantity,
        pr.reorder_level,
        CASE
            WHEN pr.stock_quantity = 0                    THEN 'Out of Stock'
            WHEN pr.stock_quantity <= pr.reorder_level    THEN 'Low Stock'
            ELSE 'In Stock'
        END AS stock_status,
        pr.stock_quantity * pr.cost_price AS stock_value
FROM Products AS pr
INNER JOIN Categories AS cat ON cat.category_id = pr.category_id;

-- ---------------------------------------------------------------------
-- View 4: vw_low_stock_products
-- Only the products that need to be re-ordered (stock <= reorder level).
-- suggested_reorder_qty aims to bring stock back to double the reorder level.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_low_stock_products AS
SELECT  pr.product_id,
        pr.product_name,
        cat.category_name,
        pr.stock_quantity,
        pr.reorder_level,
        (pr.reorder_level * 2) - pr.stock_quantity AS suggested_reorder_qty,
        CASE WHEN pr.stock_quantity = 0 THEN 'Out of Stock' ELSE 'Low Stock' END AS stock_status
FROM Products AS pr
INNER JOIN Categories AS cat ON cat.category_id = pr.category_id
WHERE pr.stock_quantity <= pr.reorder_level
  AND pr.is_active = 1;

-- ---------------------------------------------------------------------
-- View 5: vw_customer_summary
-- Every customer with their number of orders and total spend.
-- The Cancelled-order rule sits in the JOIN condition (not WHERE) so that
-- customers with no valid orders still appear with 0 orders.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_customer_summary AS
SELECT  c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.city,
        COUNT(o.order_id)                      AS total_orders,
        IFNULL(SUM(o.total_amount), 0)         AS total_spent,
        MAX(o.order_date)                      AS last_order_date
FROM Customers AS c
LEFT JOIN Orders AS o
       ON o.customer_id = c.customer_id
      AND o.status <> 'Cancelled'
GROUP BY c.customer_id, c.first_name, c.last_name, c.city;

-- ---------------------------------------------------------------------
-- View 6: vw_monthly_revenue
-- Orders, revenue and average order value for each month.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_monthly_revenue AS
SELECT  DATE_FORMAT(order_date, '%Y-%m')   AS revenue_month,
        COUNT(*)                           AS total_orders,
        SUM(total_amount)                  AS revenue,
        ROUND(AVG(total_amount), 2)        AS avg_order_value
FROM Orders
WHERE status <> 'Cancelled'
GROUP BY DATE_FORMAT(order_date, '%Y-%m');

-- ---------------------------------------------------------------------
-- View 7: vw_category_sales
-- Units sold, revenue and profit for each category.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_category_sales AS
SELECT  category_name,
        SUM(quantity)    AS units_sold,
        SUM(line_total)  AS revenue,
        SUM(profit)      AS profit
FROM vw_order_item_details          -- a view can be built on top of another view
WHERE order_status <> 'Cancelled'
GROUP BY category_name;

-- ---------------------------------------------------------------------
-- View 8: vw_top_selling_products
-- Products ranked by units sold (best sellers first).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_top_selling_products AS
SELECT  product_id,
        product_name,
        category_name,
        SUM(quantity)   AS units_sold,
        SUM(line_total) AS revenue
FROM vw_order_item_details
WHERE order_status <> 'Cancelled'
GROUP BY product_id, product_name, category_name;

-- ---------------------------------------------------------------------
-- View 9: vw_payment_summary
-- How much money came in (or is waiting) for each payment method.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_payment_summary AS
SELECT  payment_method,
        COUNT(*)                                                         AS total_payments,
        SUM(CASE WHEN payment_status = 'Paid'     THEN amount ELSE 0 END) AS amount_paid,
        SUM(CASE WHEN payment_status = 'Pending'  THEN amount ELSE 0 END) AS amount_pending,
        SUM(CASE WHEN payment_status = 'Refunded' THEN amount ELSE 0 END) AS amount_refunded
FROM Payments
GROUP BY payment_method;

-- Show all views that now exist.
SHOW FULL TABLES WHERE Table_type = 'VIEW';
