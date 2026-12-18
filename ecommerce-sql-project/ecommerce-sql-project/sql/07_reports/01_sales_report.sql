-- =====================================================================
-- File    : 01_sales_report.sql
-- Report  : SALES REPORT
-- Purpose : A management summary of sales: headline numbers, sales by
--           status, category, product, city and payment method.
-- Run     : After the views are created. Read-only.
-- Rule    : Sales/revenue exclude 'Cancelled' orders.
-- =====================================================================

USE ecommerce_db;

-- R1. Headline numbers (KPIs) in one row.
-- Orders and revenue come from Orders; units and profit come from the order items.
SELECT  (SELECT COUNT(*)           FROM Orders WHERE status <> 'Cancelled')            AS orders_placed,
        (SELECT SUM(total_amount)  FROM Orders WHERE status <> 'Cancelled')            AS total_revenue,
        (SELECT ROUND(AVG(total_amount),2) FROM Orders WHERE status <> 'Cancelled')    AS avg_order_value,
        (SELECT SUM(quantity) FROM vw_order_item_details WHERE order_status <> 'Cancelled') AS units_sold,
        (SELECT SUM(profit)   FROM vw_order_item_details WHERE order_status <> 'Cancelled') AS total_profit,
        (SELECT COUNT(*)           FROM Orders WHERE status = 'Cancelled')             AS cancelled_orders,
        (SELECT IFNULL(SUM(total_amount),0) FROM Orders WHERE status = 'Cancelled')    AS value_of_cancelled_orders;

-- R2. Sales by order status: where are our orders in the delivery process?
SELECT  status,
        COUNT(*)          AS orders,
        SUM(total_amount) AS order_value
FROM Orders
GROUP BY status
ORDER BY FIELD(status, 'Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled');

-- R3. Sales by category: units, revenue, profit and each category's share of total revenue.
SELECT  category_name,
        units_sold,
        revenue,
        profit,
        ROUND(revenue * 100 / SUM(revenue) OVER (), 1) AS revenue_share_percent   -- SUM() OVER () = grand total
FROM vw_category_sales
ORDER BY revenue DESC;

-- R4. Top 10 products by revenue.
SELECT  product_name,
        category_name,
        units_sold,
        revenue
FROM vw_top_selling_products
ORDER BY revenue DESC
LIMIT 10;

-- R5. Sales by customer city (top 10 cities).
SELECT  c.city,
        COUNT(o.order_id)  AS orders,
        SUM(o.total_amount) AS revenue
FROM Orders AS o
INNER JOIN Customers AS c ON c.customer_id = o.customer_id
WHERE o.status <> 'Cancelled'
GROUP BY c.city
ORDER BY revenue DESC
LIMIT 10;

-- R6. Payment methods: money received, waiting, and refunded.
SELECT  payment_method,
        total_payments,
        amount_paid,
        amount_pending,
        amount_refunded
FROM vw_payment_summary
ORDER BY amount_paid DESC;

-- R7. Weekday pattern: which day of the week sells the most?
SELECT  DAYNAME(order_date)   AS weekday,
        COUNT(*)              AS orders,
        SUM(total_amount)     AS revenue
FROM Orders
WHERE status <> 'Cancelled'
GROUP BY DAYNAME(order_date), DAYOFWEEK(order_date)
ORDER BY DAYOFWEEK(order_date);
