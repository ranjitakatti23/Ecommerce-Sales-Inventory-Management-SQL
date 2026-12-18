-- =====================================================================
-- File    : 02_monthly_revenue_report.sql
-- Report  : MONTHLY REVENUE REPORT
-- Purpose : Revenue trends by month and quarter, running total, growth,
--           best and worst month, and a month x category breakdown.
-- Run     : After the views are created. Read-only.
-- Change  : Replace 2026 below if you load data for another year.
-- =====================================================================

USE ecommerce_db;

-- M1. Month-by-month revenue with:
--   * running_total       : revenue added up from January until this month
--   * growth_percent      : change versus the previous month
-- Window functions (OVER) calculate across rows without collapsing them.
SELECT  revenue_month,
        total_orders,
        revenue,
        SUM(revenue) OVER (ORDER BY revenue_month)                                       AS running_total,
        ROUND((revenue - LAG(revenue) OVER (ORDER BY revenue_month))
              / LAG(revenue) OVER (ORDER BY revenue_month) * 100, 1)                     AS growth_percent
FROM vw_monthly_revenue
WHERE revenue_month LIKE '2026-%'
ORDER BY revenue_month;

-- M2. Quarterly revenue. QUARTER() returns 1 to 4.
SELECT  CONCAT('Q', QUARTER(order_date), ' ', YEAR(order_date)) AS quarter_label,
        COUNT(*)                                               AS total_orders,
        SUM(total_amount)                                      AS revenue,
        ROUND(AVG(total_amount), 2)                            AS avg_order_value
FROM Orders
WHERE status <> 'Cancelled'
  AND YEAR(order_date) = 2026
GROUP BY CONCAT('Q', QUARTER(order_date), ' ', YEAR(order_date)), YEAR(order_date), QUARTER(order_date)
ORDER BY YEAR(order_date), QUARTER(order_date);

-- M3. Best month and worst month of the year.
(SELECT 'Best month'  AS label, revenue_month, revenue FROM vw_monthly_revenue
 WHERE revenue_month LIKE '2026-%' ORDER BY revenue DESC LIMIT 1)
UNION ALL
(SELECT 'Worst month' AS label, revenue_month, revenue FROM vw_monthly_revenue
 WHERE revenue_month LIKE '2026-%' ORDER BY revenue ASC LIMIT 1);

-- M4. Revenue by month and category (a "pivot table").
-- Each SUM(CASE ...) adds up the revenue of ONE category into its own column.
SELECT  DATE_FORMAT(order_date, '%Y-%m')                                                       AS revenue_month,
        SUM(CASE WHEN category_name = 'Electronics'           THEN line_total ELSE 0 END)      AS electronics,
        SUM(CASE WHEN category_name = 'Mobiles & Accessories' THEN line_total ELSE 0 END)      AS mobiles,
        SUM(CASE WHEN category_name = 'Home & Kitchen'        THEN line_total ELSE 0 END)      AS home_kitchen,
        SUM(CASE WHEN category_name = 'Men''s Fashion'        THEN line_total ELSE 0 END)      AS mens_fashion,
        SUM(CASE WHEN category_name = 'Women''s Fashion'      THEN line_total ELSE 0 END)      AS womens_fashion,
        SUM(CASE WHEN category_name = 'Books'                 THEN line_total ELSE 0 END)      AS books,
        SUM(CASE WHEN category_name = 'Sports & Fitness'      THEN line_total ELSE 0 END)      AS sports,
        SUM(CASE WHEN category_name = 'Beauty & Personal Care' THEN line_total ELSE 0 END)     AS beauty,
        SUM(line_total)                                                                        AS month_total
FROM vw_order_item_details
WHERE order_status <> 'Cancelled'
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY revenue_month;

-- M5. Months that beat the yearly monthly-average (a simple "good month" list).
SELECT  revenue_month,
        revenue,
        ROUND((SELECT AVG(revenue) FROM vw_monthly_revenue WHERE revenue_month LIKE '2026-%'), 2) AS average_month
FROM vw_monthly_revenue
WHERE revenue_month LIKE '2026-%'
  AND revenue > (SELECT AVG(revenue) FROM vw_monthly_revenue WHERE revenue_month LIKE '2026-%')
ORDER BY revenue DESC;

-- M6. The same data from the stored procedure (growth compared with the previous month).
CALL sp_monthly_revenue_report(2026);
