# E-Commerce Sales & Inventory Management System (MySQL)

## Project Overview

The E-Commerce Sales & Inventory Management System is a database project developed using MySQL. It is designed to manage and analyze the daily operations of an online shopping platform.

The project manages customers, products, categories, orders, payments, and inventory. It also provides sales reports and business insights using SQL queries.

## Technologies Used

- MySQL
- MySQL Workbench
- SQL

## Database Modules

- **Customers:** Stores customer details and registration information.
- **Categories:** Manages product categories.
- **Products:** Maintains product details, pricing, and stock quantities.
- **Orders:** Stores customer order information.
- **Order Items:** Maintains products and quantities associated with each order.
- **Payments:** Manages payment details and payment status.
- **Inventory Log:** Tracks stock changes and inventory activities.

## SQL Concepts Implemented

- Database and Table Creation
- Primary Keys and Foreign Keys
- Constraints
- INSERT, UPDATE and DELETE
- SELECT Queries
- WHERE, ORDER BY and GROUP BY
- Aggregate Functions
- INNER JOIN and LEFT JOIN
- Subqueries
- Views
- Stored Procedures
- Triggers
- Indexes
- Sales and Inventory Analysis

## Key Features

- Customer and product management
- Order and payment tracking
- Inventory and stock management
- Low-stock product identification
- Category-wise sales analysis
- Customer purchase summaries
- Monthly revenue reports
- Automated inventory tracking using triggers
- Sales and business performance analysis

## Project Folder Structure

```text
ecommerce-sql-project/
│
├── README.md
├── LICENSE
├── run_all.sql
│
├── docs/
│   └── er_diagram.png
│
└── sql/
    ├── 00_setup_all_in_one.sql
    ├── 01_schema/
    ├── 02_data/
    ├── 03_views/
    ├── 04_stored_procedures/
    ├── 05_triggers/
    ├── 06_queries/
    ├── 07_reports/
    └── 08_tests/
```

## How to Run the Project

1. Install MySQL Server and MySQL Workbench.
2. Open MySQL Workbench.
3. Connect to your local MySQL server.
4. Open the `sql/00_setup_all_in_one.sql` file.
5. Execute the SQL script.
6. Refresh the Schemas panel.
7. Select the `ecommerce_db` database.
8. Run SQL queries to explore the database.

## Database Verification

```sql
SHOW DATABASES;

USE ecommerce_db;

SHOW TABLES;

SELECT * FROM customers;
SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM payments;
SELECT * FROM categories;
SELECT * FROM order_items;
SELECT * FROM inventory_log;
```

## ER Diagram

The Entity Relationship Diagram represents the database tables, primary keys, foreign keys, and relationships between different entities.

![E-Commerce Database ER Diagram](docs/er_diagram.png)

## Learning Outcomes

- Gained practical experience in MySQL database development.
- Learned relational database design.
- Improved SQL query-writing skills.
- Practiced joins, subqueries, and aggregate functions.
- Understood views, stored procedures, and triggers.
- Learned to analyze sales and inventory data.

## Project Information

- **Project Name:** E-Commerce Sales & Inventory Management System
- **Project Type:** SQL Database Management Project
- **Database:** MySQL
- **Tool:** MySQL Workbench
