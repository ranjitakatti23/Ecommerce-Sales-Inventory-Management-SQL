# E-Commerce Sales and Inventory Management System (MySQL)

![MySQL](https://img.shields.io/badge/MySQL-8.0%2B-4479A1?logo=mysql&logoColor=white)
![Pure SQL](https://img.shields.io/badge/Language-Pure%20SQL-5B3DF5)
![Tables](https://img.shields.io/badge/Tables-7-12B886)
![Sample records](https://img.shields.io/badge/Sample%20records-318-FFB224)

A complete, beginner-friendly **MySQL** project that models an online store: customers, products, orders, payments and stock. It covers everything a junior data or database role asks for: table design with constraints, 300+ sample records, CRUD, joins, aggregation, subqueries, views, stored procedures, triggers and business reports. Every SQL file is commented in simple English.

> **100% SQL.** No Java, Python or any other language is needed to run this project.

---

## Table of contents

1. [Project description](#project-description)
2. [Features](#features)
3. [Database schema and ER diagram](#database-schema-and-er-diagram)
4. [Business rules](#business-rules)
5. [Project structure](#project-structure)
6. [Installation](#installation)
7. [How to explore the project](#how-to-explore-the-project)
8. [Example queries and outputs](#example-queries-and-outputs)
9. [Views, stored procedures and triggers](#views-stored-procedures-and-triggers)
10. [Testing and validation](#testing-and-validation)
11. [Troubleshooting](#troubleshooting)
12. [Skills demonstrated](#skills-demonstrated)
13. [Future improvements](#future-improvements)

---

## Project description

An online store needs answers to everyday questions: *How much did we sell this month? Who are our best customers? Which products are about to run out?* This project builds the MySQL database behind such a store and answers those questions with SQL.

When a customer places an order, the database itself keeps stock, order totals and payment status correct, using constraints, triggers and stored procedures, so bad data cannot get in.

| Item | Count |
| --- | --- |
| Categories | 8 |
| Customers | 40 |
| Products | 40 |
| Orders | 60 (January to December 2026) |
| Order items | 110 |
| Payments | 60 |
| **Total sample records** | **318** |

## Features

- **7 normalised tables** with primary keys, foreign keys, `NOT NULL`, `UNIQUE`, `CHECK`, `DEFAULT` and `AUTO_INCREMENT` (a generated column for line totals, plus a bonus `Inventory_Log` audit table).
- **318 realistic sample records**: Indian customers and cities, rupee prices, mixed order statuses and payment methods.
- **CRUD**: `INSERT`, `UPDATE`, `DELETE` and `SELECT`, including safe updates with `START TRANSACTION` / `ROLLBACK`.
- **Joins**: `INNER JOIN`, `LEFT JOIN`, `RIGHT JOIN`, self join and joins across 4 to 6 tables.
- **Analysis**: `GROUP BY`, `HAVING`, `ORDER BY`, aggregate functions, `WITH ROLLUP`, window functions (`RANK`, `ROW_NUMBER`, `LAG`) and CTEs.
- **Subqueries**: scalar, `IN` / `NOT IN`, `EXISTS`, correlated, derived tables, `ANY` / `ALL`, nested.
- **9 views** for orders, inventory, customers, revenue and category sales.
- **9 stored procedures**: place order, cancel order, update status, restock, and reports.
- **10 triggers**: automatic stock updates, order totals, payment checks, status protection and an inventory log.
- **Reports**: sales, monthly revenue, top customers and low stock.
- **Integrity test-suite**: 11 checks that all show `PASS`.
- **Comments in simple English** on every important query.

## Database schema and ER diagram

![ER diagram](docs/er_diagram.png)

The diagram as code (Mermaid, rendered by GitHub) and a plain-English table of relationships are in [docs/er_diagram.md](docs/er_diagram.md). Every column, type and constraint is listed in [docs/data_dictionary.md](docs/data_dictionary.md).

| Table | Purpose | Main constraints |
| --- | --- | --- |
| `Customers` | Registered customers | PK `customer_id`; UNIQUE `email`, `phone`; CHECK email format |
| `Categories` | Product groups | PK `category_id`; UNIQUE `category_name` |
| `Products` | Items for sale and their stock | PK; UNIQUE `sku`; FK to Categories; CHECK `price > 0`, `cost_price <= price`, `stock_quantity >= 0` |
| `Orders` | One row per order | PK; FK to Customers; ENUM `status`; CHECK `total_amount >= 0` |
| `Order_Items` | Products inside an order | PK; FK to Orders (CASCADE) and Products; UNIQUE (`order_id`, `product_id`); CHECK `quantity > 0`; generated `line_total` |
| `Payments` | One payment per order | PK; UNIQUE `order_id`, `transaction_ref`; FK to Orders; ENUM method and status; CHECK `amount > 0` |
| `Inventory_Log` | History of every stock change (bonus) | PK; FK to Products |

**Relationships:** Categories 1:N Products, Customers 1:N Orders, Orders 1:N Order_Items, Products 1:N Order_Items, Orders 1:1 Payments, Products 1:N Inventory_Log.

## Business rules

- **Revenue and sales** count every order whose status is not `Cancelled`.
- A product's **stock** can never go below zero. A product is **low on stock** when `stock_quantity <= reorder_level`.
- A **payment** must equal the order total. A paid order moves from `Pending` to `Processing` automatically.
- A **cancelled** order returns its items to stock and can never be re-opened. A **delivered** order cannot change status.
- Order items store the **price at the time of purchase**, so later price changes do not rewrite history.

## Project structure

```
ecommerce-sql-project/
|-- README.md
|-- LICENSE
|-- run_all.sql                          <- command-line one-step setup
|-- docs/
|   |-- er_diagram.png / er_diagram.svg  <- ER diagram
|   |-- er_diagram.md                    <- Mermaid diagram + relationships
|   +-- data_dictionary.md               <- every table and column explained
+-- sql/
    |-- 00_setup_all_in_one.sql          <- ONE FILE that builds everything (best for Workbench)
    |-- 01_schema/
    |   |-- 01_create_database.sql
    |   +-- 02_create_tables.sql
    |-- 02_data/
    |   |-- 01_insert_categories.sql ... 06_insert_payments.sql
    |   +-- 07_verify_data.sql
    |-- 03_views/
    |   +-- 01_create_views.sql
    |-- 04_stored_procedures/
    |   |-- 01_create_procedures.sql
    |   +-- 02_procedure_demo.sql
    |-- 05_triggers/
    |   |-- 01_create_triggers.sql
    |   +-- 02_trigger_demo.sql
    |-- 06_queries/
    |   |-- 01_crud_operations.sql       <- INSERT / UPDATE / DELETE
    |   |-- 02_select_queries.sql
    |   |-- 03_joins.sql
    |   |-- 04_group_by_having.sql
    |   +-- 05_subqueries.sql
    |-- 07_reports/
    |   |-- 01_sales_report.sql
    |   |-- 02_monthly_revenue_report.sql
    |   |-- 03_top_customers_report.sql
    |   +-- 04_low_stock_report.sql
    +-- 08_tests/
        +-- 01_data_integrity_checks.sql
```

The folder numbers show the **order to run the files**.

## Installation

### Requirements

- **MySQL 8.0.16 or newer** (older versions ignore `CHECK` constraints and do not support window functions).
- **MySQL Workbench** (or any MySQL client).

### Option A: MySQL Workbench, one click (recommended)

1. Open MySQL Workbench and connect to your local MySQL server.
2. Choose **File > Open SQL Script...** and select `sql/00_setup_all_in_one.sql`.
3. Click the **lightning bolt** (Execute) button. After a few seconds the database `ecommerce_db` is ready.
4. Click the **refresh** icon in the Schemas panel on the left to see `ecommerce_db` with its tables, views, procedures and triggers.

> Re-running the script is safe: it deletes and rebuilds `ecommerce_db` from scratch.

### Option B: MySQL Workbench, file by file

Open and execute the files in this order (each one starts with `USE ecommerce_db;`):

| Step | File |
| --- | --- |
| 1 | `sql/01_schema/01_create_database.sql` |
| 2 | `sql/01_schema/02_create_tables.sql` |
| 3 | `sql/02_data/01_insert_categories.sql`, then `02` to `06` in number order |
| 4 | `sql/02_data/07_verify_data.sql` (checks the data) |
| 5 | `sql/03_views/01_create_views.sql` |
| 6 | `sql/04_stored_procedures/01_create_procedures.sql` |
| 7 | `sql/05_triggers/01_create_triggers.sql` |

> The triggers come **after** the data on purpose, so the sample data is loaded exactly as written.

### Option C: Command line

Open a terminal in the project folder and run:

```bash
mysql -u root -p < run_all.sql
```

## How to explore the project

After the setup, open these files (Workbench: **File > Open SQL Script**) and run them. Place the cursor inside a statement and press **Ctrl + Enter** to run just that statement.

1. `06_queries/02_select_queries.sql`: basic `SELECT`
2. `06_queries/03_joins.sql`: joins
3. `06_queries/04_group_by_having.sql`: totals and grouping
4. `06_queries/05_subqueries.sql`: subqueries
5. `06_queries/01_crud_operations.sql`: add, change, delete rows (it cleans up after itself)
6. `03_views` / `04_stored_procedures` / `05_triggers`: demos
7. `07_reports/*`: the four business reports
8. `08_tests/01_data_integrity_checks.sql`: should show 11 x `PASS`

## Example queries and outputs

All outputs below were produced by running the scripts on a fresh installation.

### 1. Row counts after loading the sample data

```sql
-- 02_data/07_verify_data.sql
SELECT 'Customers' AS table_name, COUNT(*) AS total_rows FROM Customers
UNION ALL SELECT 'Products', COUNT(*) FROM Products
UNION ALL SELECT 'Orders', COUNT(*) FROM Orders;   -- (and so on for every table)
```

```
+-------------+------------+
| table_name  | total_rows |
+-------------+------------+
| Categories  |          8 |
| Customers   |         40 |
| Products    |         40 |
| Orders      |         60 |
| Order_Items |        110 |
| Payments    |         60 |
+-------------+------------+
```

### 2. INNER JOIN: products with their category

```sql
SELECT p.product_id, p.product_name, c.category_name, p.price
FROM Products AS p
INNER JOIN Categories AS c ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name
LIMIT 5;
```

```
+------------+------------------------+------------------------+---------+
| product_id | product_name           | category_name          | price   |
+------------+------------------------+------------------------+---------+
|         39 | Electric Beard Trimmer | Beauty & Personal Care | 1499.00 |
|         37 | Herbal Shampoo 500ml   | Beauty & Personal Care |  449.00 |
|         40 | Perfume 100ml          | Beauty & Personal Care | 1299.00 |
|         38 | Sunscreen SPF 50       | Beauty & Personal Care |  399.00 |
|         36 | Vitamin C Face Serum   | Beauty & Personal Care |  699.00 |
+------------+------------------------+------------------------+---------+
```

### 3. LEFT JOIN: customers who never placed an order

```sql
SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name, c.city
FROM Customers AS c
LEFT JOIN Orders AS o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;
```

```
+-------------+---------------+-----------+
| customer_id | customer_name | city      |
+-------------+---------------+-----------+
|          33 | Yash Thakur   | Shimla    |
|          34 | Nandini Rajan | Madurai   |
|          35 | Ishaan Bajaj  | Gurugram  |
|          36 | Tanvi Kamath  | Belagavi  |
|          37 | Deepak Chopra | Amritsar  |
|          38 | Swati Mishra  | Varanasi  |
|          39 | Ramesh Pandey | Ranchi    |
|          40 | Fatima Khan   | Hyderabad |
+-------------+---------------+-----------+
```

### 4. Multiple-table JOIN: who bought what

```sql
SELECT o.order_id, CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       p.product_name, oi.quantity, oi.line_total
FROM Customers AS c
INNER JOIN Orders      AS o  ON o.customer_id = c.customer_id
INNER JOIN Order_Items AS oi ON oi.order_id   = o.order_id
INNER JOIN Products    AS p  ON p.product_id  = oi.product_id
ORDER BY o.order_id, p.product_name
LIMIT 6;
```

```
+----------+---------------+----------------------------------+----------+------------+
| order_id | customer_name | product_name                     | quantity | line_total |
+----------+---------------+----------------------------------+----------+------------+
|        1 | Nikhil Verma  | Mixer Grinder 750W               |        1 |    3299.00 |
|        1 | Nikhil Verma  | Shockproof Phone Case            |        2 |     798.00 |
|        1 | Nikhil Verma  | Vacuum Insulated Water Bottle 1L |        2 |    1398.00 |
|        2 | Neha Bhat     | 43-inch 4K Smart LED TV          |        1 |   28999.00 |
|        2 | Neha Bhat     | World History Illustrated        |        1 |     899.00 |
|        3 | Tejas Gowda   | Badminton Racket Pair            |        2 |    3198.00 |
+----------+---------------+----------------------------------+----------+------------+
```

### 5. GROUP BY with aggregate functions: revenue per category

```sql
SELECT c.category_name, COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity) AS units_sold, SUM(oi.line_total) AS revenue
FROM Categories AS c
INNER JOIN Products    AS p  ON p.category_id = c.category_id
INNER JOIN Order_Items AS oi ON oi.product_id = p.product_id
INNER JOIN Orders      AS o  ON o.order_id    = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY c.category_name
ORDER BY revenue DESC;
```

```
+------------------------+--------+------------+-----------+
| category_name          | orders | units_sold | revenue   |
+------------------------+--------+------------+-----------+
| Electronics            |     12 |         19 | 122081.00 |
| Mobiles & Accessories  |     14 |         22 | 102328.00 |
| Women's Fashion        |      9 |         17 |  44083.00 |
| Home & Kitchen         |     11 |         14 |  34086.00 |
| Men's Fashion          |     11 |         15 |  28485.00 |
| Sports & Fitness       |      9 |         13 |  19787.00 |
| Beauty & Personal Care |     15 |         25 |  15725.00 |
| Books                  |     13 |         23 |  15527.00 |
+------------------------+--------+------------+-----------+
```

### 6. HAVING: customers with 3 or more orders

```sql
SELECT customer_id, COUNT(*) AS number_of_orders, SUM(total_amount) AS total_spent
FROM Orders
WHERE status <> 'Cancelled'
GROUP BY customer_id
HAVING COUNT(*) >= 3
ORDER BY total_spent DESC;
```

```
+-------------+------------------+-------------+
| customer_id | number_of_orders | total_spent |
+-------------+------------------+-------------+
|          20 |                4 |    36794.00 |
|           9 |                3 |    27940.00 |
|           2 |                4 |    24737.00 |
|          22 |                3 |    10589.00 |
|           6 |                3 |     5395.00 |
|           8 |                3 |     2196.00 |
+-------------+------------------+-------------+
```

### 7. Subquery: products priced above the average

```sql
SELECT product_name, price
FROM Products
WHERE price > (SELECT AVG(price) FROM Products)
ORDER BY price DESC;
```

```
+-----------------------------+----------+
| product_name                | price    |
+-----------------------------+----------+
| 43-inch 4K Smart LED TV     | 28999.00 |
| 5G Smartphone 128GB         | 17999.00 |
| Air Fryer 4L                |  5999.00 |
| Silk Saree                  |  4999.00 |
| Smart Watch Fitness Tracker |  3499.00 |
| Mixer Grinder 750W          |  3299.00 |
| Running Shoes               |  2999.00 |
+-----------------------------+----------+
```

### 8. Sales report: headline numbers

```sql
-- 07_reports/01_sales_report.sql  (R1)
```

```
+---------------+---------------+-----------------+------------+--------------+------------------+
| orders_placed | total_revenue | avg_order_value | units_sold | total_profit | cancelled_orders |
+---------------+---------------+-----------------+------------+--------------+------------------+
|            56 |     382102.00 |         6823.25 |        148 |    128112.00 |                4 |
+---------------+---------------+-----------------+------------+--------------+------------------+
```

### 9. Sales report: category sales with revenue share

```
+------------------------+------------+-----------+----------+-----------------------+
| category_name          | units_sold | revenue   | profit   | revenue_share_percent |
+------------------------+------------+-----------+----------+-----------------------+
| Electronics            |         19 | 122081.00 | 36061.00 |                  31.9 |
| Mobiles & Accessories  |         22 | 102328.00 | 24838.00 |                  26.8 |
| Women's Fashion        |         17 |  44083.00 | 17233.00 |                  11.5 |
| Home & Kitchen         |         14 |  34086.00 | 11906.00 |                   8.9 |
| Men's Fashion          |         15 |  28485.00 | 12745.00 |                   7.5 |
| Sports & Fitness       |         13 |  19787.00 |  8587.00 |                   5.2 |
| Beauty & Personal Care |         25 |  15725.00 |  8595.00 |                   4.1 |
| Books                  |         23 |  15527.00 |  8147.00 |                   4.1 |
+------------------------+------------+-----------+----------+-----------------------+
```

### 10. Monthly revenue report with running total and growth

Uses the view `vw_monthly_revenue` and the window functions `SUM() OVER` and `LAG()`.

```sql
SELECT revenue_month, total_orders, revenue,
       SUM(revenue) OVER (ORDER BY revenue_month) AS running_total,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY revenue_month))
             / LAG(revenue) OVER (ORDER BY revenue_month) * 100, 1) AS growth_percent
FROM vw_monthly_revenue
WHERE revenue_month LIKE '2026-%'
ORDER BY revenue_month;
```

```
+---------------+--------------+----------+---------------+----------------+
| revenue_month | total_orders | revenue  | running_total | growth_percent |
+---------------+--------------+----------+---------------+----------------+
| 2026-01       |            3 | 46487.00 |      46487.00 |           NULL |
| 2026-02       |            4 | 48692.00 |      95179.00 |            4.7 |
| 2026-03       |            4 | 48138.00 |     143317.00 |           -1.1 |
| 2026-04       |            5 | 18288.00 |     161605.00 |          -62.0 |
| 2026-05       |            6 | 72582.00 |     234187.00 |          296.9 |
| 2026-06       |            3 | 14645.00 |     248832.00 |          -79.8 |
| 2026-07       |            3 |  5694.00 |     254526.00 |          -61.1 |
| 2026-08       |            5 |  8693.00 |     263219.00 |           52.7 |
| 2026-09       |            6 | 37429.00 |     300648.00 |          330.6 |
| 2026-10       |            6 | 52983.00 |     353631.00 |           41.6 |
| 2026-11       |            6 | 12788.00 |     366419.00 |          -75.9 |
| 2026-12       |            5 | 15683.00 |     382102.00 |           22.6 |
+---------------+--------------+----------+---------------+----------------+
```

### 11. Top customers report

```sql
SELECT RANK() OVER (ORDER BY total_spent DESC) AS spend_rank,
       customer_id, customer_name, city, total_orders, total_spent
FROM vw_customer_summary
WHERE total_orders > 0
ORDER BY spend_rank, customer_id
LIMIT 5;
```

```
+------------+-------------+-----------------+---------------+--------------+-------------+
| spend_rank | customer_id | customer_name   | city          | total_orders | total_spent |
+------------+-------------+-----------------+---------------+--------------+-------------+
|          1 |          15 | Rahul Mehta     | Surat         |            2 |    54594.00 |
|          2 |          20 | Neha Bhat       | Bengaluru     |            4 |    36794.00 |
|          3 |          30 | Shreya Banerjee | Howrah        |            1 |    29898.00 |
|          4 |           9 | Rohan Joshi     | Pune          |            3 |    27940.00 |
|          5 |          18 | Pooja Naidu     | Visakhapatnam |            2 |    27689.00 |
+------------+-------------+-----------------+---------------+--------------+-------------+
```

### 12. Low-stock report

```sql
SELECT product_id, product_name, category_name, stock_quantity,
       reorder_level, suggested_reorder_qty, stock_status
FROM vw_low_stock_products
ORDER BY stock_quantity ASC, product_name;
```

```
+------------+------------------------------+------------------------+----------------+---------------+-----------------------+--------------+
| product_id | product_name                 | category_name          | stock_quantity | reorder_level | suggested_reorder_qty | stock_status |
+------------+------------------------------+------------------------+----------------+---------------+-----------------------+--------------+
|          4 | Smart Watch Fitness Tracker  | Electronics            |              0 |            10 |                    20 | Out of Stock |
|         22 | Silk Saree                   | Women's Fashion        |              3 |             8 |                    13 | Low Stock    |
|          2 | 43-inch 4K Smart LED TV      | Electronics            |              4 |             5 |                     6 | Low Stock    |
|         38 | Sunscreen SPF 50             | Beauty & Personal Care |              5 |            20 |                    35 | Low Stock    |
|         13 | Air Fryer 4L                 | Home & Kitchen         |              6 |            10 |                    14 | Low Stock    |
|          6 | 5G Smartphone 128GB          | Mobiles & Accessories  |              8 |            10 |                    12 | Low Stock    |
|         32 | Adjustable Dumbbell Set 10kg | Sports & Fitness       |              9 |            10 |                    11 | Low Stock    |
|         34 | Football Size 5              | Sports & Fitness       |             12 |            15 |                    18 | Low Stock    |
+------------+------------------------------+------------------------+----------------+---------------+-----------------------+--------------+
```

### 13. Stored procedure: sales report for a date range

```sql
CALL sp_sales_report('2026-01-01', '2026-03-31');
```

```
+------------+------------+--------------+---------------+-----------------+
| from_date  | to_date    | total_orders | total_revenue | avg_order_value |
+------------+------------+--------------+---------------+-----------------+
| 2026-01-01 | 2026-03-31 |           11 |     143317.00 |        13028.82 |
+------------+------------+--------------+---------------+-----------------+
+-----------------------+------------+----------+----------+
| category_name         | units_sold | revenue  | profit   |
+-----------------------+------------+----------+----------+
| Electronics           |          7 | 69093.00 | 19393.00 |
| Mobiles & Accessories |          5 | 37045.00 |  8275.00 |
| Women's Fashion       |          7 | 14993.00 |  6233.00 |
| Sports & Fitness      |          5 |  8195.00 |  3515.00 |
| Men's Fashion         |          3 |  7497.00 |  3277.00 |
| Home & Kitchen        |          3 |  4697.00 |  1727.00 |
| Books                 |          3 |  1797.00 |   957.00 |
+-----------------------+------------+----------+----------+
```

### 14. Triggers in action (from `05_triggers/02_trigger_demo.sql`)

A new order for 2 gaming mice and 1 phone case is inserted. The triggers reduce the stock, fill in the order total and write the log, then restore everything when the order is cancelled:

```
Stock before            :  product 5 = 120,  product 8 = 300
After inserting the order: product 5 = 118,  product 8 = 299,  order total = 2197.00
After a Paid payment     : order status Pending -> Processing
After cancelling         : product 5 = 120,  product 8 = 300   (stock restored)

Inventory_Log
+--------+------------+-----------------+-----------+-----------+---------------------+
| log_id | product_id | change_quantity | old_stock | new_stock | reason              |
+--------+------------+-----------------+-----------+-----------+---------------------+
|      1 |          5 |              -2 |       120 |       118 | Sold in order #61   |
|      2 |          8 |              -1 |       300 |       299 | Sold in order #61   |
|      3 |          5 |               2 |       118 |       120 | Order #61 cancelled |
|      4 |          8 |               1 |       299 |       300 | Order #61 cancelled |
+--------+------------+-----------------+-----------+-----------+---------------------+
```

## Views, stored procedures and triggers

### Views (`sql/03_views/01_create_views.sql`)

| View | What it shows |
| --- | --- |
| `vw_order_summary` | Every order with customer name and payment info |
| `vw_order_item_details` | Every order line with category, revenue and profit |
| `vw_product_inventory` | Stock of every product with `In Stock` / `Low Stock` / `Out of Stock` |
| `vw_low_stock_products` | Only products that must be re-ordered, with a suggested quantity |
| `vw_customer_summary` | Orders and total spend per customer (including customers with none) |
| `vw_monthly_revenue` | Orders, revenue and average order value per month |
| `vw_category_sales` | Units, revenue and profit per category |
| `vw_top_selling_products` | Units sold and revenue per product |
| `vw_payment_summary` | Paid, pending and refunded money per payment method |

### Stored procedures (`sql/04_stored_procedures/01_create_procedures.sql`)

| Procedure | What it does | Example |
| --- | --- | --- |
| `sp_place_order` | Creates an order, adds the item and records the payment in one safe transaction | `CALL sp_place_order(9, 31, 2, 'UPI', @order_id);` |
| `sp_cancel_order` | Cancels an order, restores stock, refunds the payment | `CALL sp_cancel_order(@order_id);` |
| `sp_update_order_status` | Moves an order forward (Pending, Processing, Shipped, Delivered) | `CALL sp_update_order_status(@order_id, 'Shipped');` |
| `sp_restock_product` | Adds received units to stock and logs it | `CALL sp_restock_product(4, 25);` |
| `sp_customer_order_history` | All orders of one customer | `CALL sp_customer_order_history(1);` |
| `sp_sales_report` | Sales totals and category split for a date range | `CALL sp_sales_report('2026-01-01','2026-06-30');` |
| `sp_monthly_revenue_report` | Monthly revenue with growth for a year | `CALL sp_monthly_revenue_report(2026);` |
| `sp_top_customers` | Top N customers by spend | `CALL sp_top_customers(5);` |
| `sp_low_stock_report` | Low-stock products (all or one category) | `CALL sp_low_stock_report(NULL);` |

Procedures that change data use `START TRANSACTION`, `COMMIT`, an error handler with `ROLLBACK`, and `SIGNAL` to show clear error messages.

### Triggers (`sql/05_triggers/01_create_triggers.sql`)

| Trigger | Table and event | What it does |
| --- | --- | --- |
| `trg_customers_before_insert` / `_update` | Customers, before insert / update | Stores emails in lowercase without spaces |
| `trg_items_before_insert` | Order_Items, before insert | Blocks items with insufficient stock or inactive products |
| `trg_items_after_insert` | Order_Items, after insert | Reduces stock, writes the log, recalculates the order total |
| `trg_items_after_delete` | Order_Items, after delete | Returns stock and recalculates the order total |
| `trg_orders_before_update` | Orders, before update | Blocks re-opening a cancelled order or changing a delivered one |
| `trg_orders_after_update` | Orders, after update | Restores stock when an order becomes `Cancelled` |
| `trg_payments_before_insert` | Payments, before insert | Payment amount must equal the order total |
| `trg_payments_after_insert` / `_update` | Payments, after insert / update | A `Paid` payment moves a `Pending` order to `Processing` |

## Testing and validation

The project was tested on **MySQL 8.0** with the default `sql_mode` (`ONLY_FULL_GROUP_BY`, `STRICT_TRANS_TABLES`), the same strict mode MySQL Workbench uses.

- Built the database from scratch with **both** `run_all.sql` and `00_setup_all_in_one.sql`. Both produce identical data.
- Ran every query, demo and report file: no errors, and the data is unchanged afterwards (the CRUD, trigger and procedure demos clean up after themselves).
- `sql/08_tests/01_data_integrity_checks.sql` runs 11 checks (totals match items, payments match totals, no negative stock, cancelled orders refunded, and more). All return `PASS`.
- Confirmed the protections work: insufficient stock, wrong payment amount, invalid email, negative price, duplicate email, deleting a customer with orders and re-opening a cancelled order are all rejected with a clear error.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `Error 1175: You are using safe update mode` | Workbench Safe Updates blocks some `UPDATE`/`DELETE` statements. `01_crud_operations.sql` already turns it off for its session with `SET SQL_SAFE_UPDATES = 0;`. You can also turn it off in **Edit > Preferences > SQL Editor**. |
| `CHECK` constraints are not enforced | You are on MySQL older than 8.0.16. Upgrade to MySQL 8.0.16+. |
| `Error 1064` near `DELIMITER` or `$$` | Run the whole file with the lightning bolt (Execute All), not a selected part. Some other clients do not understand `DELIMITER`; use Workbench or the `mysql` command-line client. |
| `Unknown database 'ecommerce_db'` | Run `00_setup_all_in_one.sql` (or steps 1 and 2) first. |
| `Table 'ecommerce_db.customers' doesn't exist` on Linux | Table names are case-sensitive on Linux. Write them exactly as in the scripts (`Customers`, `Order_Items`). |
| `SOURCE` does not work in Workbench | `run_all.sql` is for the command line. In Workbench use `sql/00_setup_all_in_one.sql`. |
| `Error 1442` when writing your own trigger | MySQL does not let a trigger change a table that the same statement is reading. Read the value into a variable first. |

## Skills demonstrated

- Relational database design, normalisation and ER modelling
- Data integrity with constraints, foreign keys and triggers
- Writing clean, commented SQL: DDL, DML, DQL, TCL
- Joins, aggregation, window functions, CTEs and subqueries
- Views, stored procedures with transactions and error handling
- Business reporting: revenue, customer segmentation and inventory analysis
- Testing and documentation

**Resume bullets you can adapt:**

- Designed and implemented a 7-table MySQL database for an e-commerce store, with primary and foreign keys, CHECK and UNIQUE constraints, and 300+ sample records.
- Automated stock updates, order totals and payment validation using 10 triggers and 9 stored procedures with transaction handling and error signalling.
- Built 9 views and 4 business reports (sales, monthly revenue, top customers, low stock) using joins, subqueries, window functions and CTEs.
- Wrote an 11-check data-integrity test suite and full documentation (ER diagram, data dictionary, setup guide).

## Future improvements

- Multiple payments per order (partial payments and refunds) and a separate `Addresses` table
- Product reviews, coupons and discount tables
- Supplier and purchase-order tables to automate restocking
- Role-based users and privileges (`GRANT`) for admin, sales and read-only access
- Scheduled `EVENT`s for nightly low-stock alerts and monthly summaries
- Partitioning and extra indexes for very large order tables

## Author

Built by Ranjita Katti as a MySQL portfolio project.
