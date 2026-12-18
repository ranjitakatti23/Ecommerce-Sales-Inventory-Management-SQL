-- =====================================================================
-- File    : 03_top_customers_report.sql
-- Report  : TOP CUSTOMERS REPORT
-- Purpose : Who are our best customers, how loyal are they, and who
--           should marketing contact?
-- Run     : After the views are created. Read-only.
-- =====================================================================

USE ecommerce_db;

-- We use a fixed "as of" date so the report gives the same result every time.
-- To use today's date, change the next line to:  SET @as_of_date = CURDATE();
SET @as_of_date = '2026-12-17';

-- T1. Top 10 customers by total spend, with a rank.
-- RANK() gives the same rank to ties and skips the next number.
SELECT  RANK() OVER (ORDER BY total_spent DESC) AS spend_rank,
        customer_id,
        customer_name,
        city,
        total_orders,
        total_spent,
        ROUND(total_spent / total_orders, 2)     AS avg_order_value,
        last_order_date
FROM vw_customer_summary
WHERE total_orders > 0
ORDER BY spend_rank, customer_id
LIMIT 10;

-- T2. Customer segments: Gold / Silver / Bronze / No purchase, based on total spend.
SELECT  segment,
        COUNT(*)                  AS customers,
        SUM(total_spent)          AS segment_revenue
FROM (
        SELECT  customer_id,
                total_spent,
                CASE
                    WHEN total_spent >= 40000 THEN '1 - Gold (Rs. 40,000+)'
                    WHEN total_spent >= 15000 THEN '2 - Silver (Rs. 15,000+)'
                    WHEN total_spent >  0     THEN '3 - Bronze (under Rs. 15,000)'
                    ELSE                           '4 - No purchase yet'
                END AS segment
        FROM vw_customer_summary
     ) AS segments
GROUP BY segment
ORDER BY segment;

-- T3. Loyalty: how many customers ordered once, twice, or three or more times?
SELECT  CASE
            WHEN total_orders = 0 THEN 'Never ordered'
            WHEN total_orders = 1 THEN 'One-time buyer'
            WHEN total_orders = 2 THEN 'Two orders'
            ELSE 'Loyal (3+ orders)'
        END AS customer_type,
        COUNT(*) AS customers
FROM vw_customer_summary
GROUP BY customer_type
ORDER BY MIN(total_orders);

-- T4. Best customer in every city (ROW_NUMBER restarts at 1 for each city).
SELECT city, customer_name, total_orders, total_spent
FROM (
        SELECT  city,
                customer_name,
                total_orders,
                total_spent,
                ROW_NUMBER() OVER (PARTITION BY city ORDER BY total_spent DESC) AS rn
        FROM vw_customer_summary
        WHERE total_orders > 0
     ) AS ranked
WHERE rn = 1
ORDER BY total_spent DESC
LIMIT 10;

-- T5. "Win-back" list: customers whose last order is more than 90 days before the as-of date.
SELECT  customer_id,
        customer_name,
        city,
        last_order_date,
        DATEDIFF(@as_of_date, last_order_date) AS days_since_last_order,
        total_spent
FROM vw_customer_summary
WHERE total_orders > 0
  AND DATEDIFF(@as_of_date, last_order_date) > 90
ORDER BY days_since_last_order DESC
LIMIT 10;

-- T6. Registered customers who never bought anything (good for a welcome-offer email).
SELECT  customer_id,
        customer_name,
        city,
        (SELECT registration_date FROM Customers AS c WHERE c.customer_id = s.customer_id) AS registered_on
FROM vw_customer_summary AS s
WHERE total_orders = 0
ORDER BY customer_id;

-- T7. The same top customers from the stored procedure (top 5).
CALL sp_top_customers(5);
