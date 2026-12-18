-- =====================================================================
-- File    : 04_low_stock_report.sql
-- Report  : LOW STOCK / INVENTORY REPORT
-- Purpose : Which products must be re-ordered, how much stock is worth,
--           and which products are slow movers.
-- Run     : After the views are created. Read-only.
-- =====================================================================

USE ecommerce_db;

-- Fixed "as of" date so results are repeatable (use CURDATE() for live data).
SET @as_of_date = '2026-12-17';

-- L1. Products that need re-ordering (stock at or below the reorder level).
-- suggested_reorder_qty brings stock back up to double the reorder level.
SELECT  product_id,
        product_name,
        category_name,
        stock_quantity,
        reorder_level,
        suggested_reorder_qty,
        stock_status
FROM vw_low_stock_products
ORDER BY stock_quantity ASC, product_name;

-- L2. Out-of-stock products only (nothing left to sell!).
SELECT product_id, product_name, category_name, price
FROM vw_product_inventory
WHERE stock_status = 'Out of Stock';

-- L3. Stock health summary per category: how many products are In Stock, Low or Out.
SELECT  category_name,
        COUNT(*)                                                    AS products,
        SUM(CASE WHEN stock_status = 'In Stock'     THEN 1 ELSE 0 END) AS in_stock,
        SUM(CASE WHEN stock_status = 'Low Stock'    THEN 1 ELSE 0 END) AS low_stock,
        SUM(CASE WHEN stock_status = 'Out of Stock' THEN 1 ELSE 0 END) AS out_of_stock
FROM vw_product_inventory
GROUP BY category_name
ORDER BY low_stock + out_of_stock DESC, category_name;

-- L4. Money tied up in stock, per category (units x cost price).
SELECT  category_name,
        SUM(stock_quantity)  AS units_in_stock,
        SUM(stock_value)     AS stock_value
FROM vw_product_inventory
GROUP BY category_name
ORDER BY stock_value DESC;

-- L5. Cost of the suggested re-order (what we would need to spend to refill low-stock items).
SELECT  lsp.product_name,
        lsp.suggested_reorder_qty,
        p.cost_price,
        lsp.suggested_reorder_qty * p.cost_price AS estimated_cost
FROM vw_low_stock_products AS lsp
INNER JOIN Products AS p ON p.product_id = lsp.product_id
ORDER BY estimated_cost DESC;

-- L6. Urgency: low-stock products with how fast they sell.
-- units_last_90_days = units sold in the 90 days before the as-of date.
-- days_of_stock_left = stock / average daily sales (NULL = no recent sales, so no rush).
SELECT  lsp.product_name,
        lsp.stock_quantity,
        IFNULL(s.units_sold, 0)                                        AS units_last_90_days,
        ROUND(lsp.stock_quantity / NULLIF(s.units_sold / 90, 0), 0)    AS days_of_stock_left
FROM vw_low_stock_products AS lsp
LEFT JOIN (
        SELECT  oi.product_id, SUM(oi.quantity) AS units_sold
        FROM Order_Items AS oi
        INNER JOIN Orders AS o ON o.order_id = oi.order_id
        WHERE o.status <> 'Cancelled'
          AND o.order_date >= DATE_SUB(@as_of_date, INTERVAL 90 DAY)
        GROUP BY oi.product_id
     ) AS s ON s.product_id = lsp.product_id
ORDER BY days_of_stock_left IS NULL, days_of_stock_left;

-- L7. Slow movers: well-stocked products (stock above 100) that sold 2 units or fewer all year.
SELECT  p.product_name,
        p.stock_quantity,
        IFNULL(SUM(CASE WHEN o.status <> 'Cancelled' THEN oi.quantity END), 0) AS units_sold_this_year
FROM Products AS p
LEFT JOIN Order_Items AS oi ON oi.product_id = p.product_id
LEFT JOIN Orders      AS o  ON o.order_id    = oi.order_id
WHERE p.stock_quantity > 100
GROUP BY p.product_id, p.product_name, p.stock_quantity
HAVING units_sold_this_year <= 2
ORDER BY p.stock_quantity DESC;

-- L8. The same list from the stored procedure. NULL = all categories; try CALL sp_low_stock_report(1);
CALL sp_low_stock_report(NULL);

-- L9. Latest stock movements recorded by triggers and procedures (empty until you place or cancel orders).
SELECT  l.log_id, p.product_name, l.change_quantity, l.old_stock, l.new_stock, l.reason, l.log_date
FROM Inventory_Log AS l
INNER JOIN Products AS p ON p.product_id = l.product_id
ORDER BY l.log_id DESC
LIMIT 10;
