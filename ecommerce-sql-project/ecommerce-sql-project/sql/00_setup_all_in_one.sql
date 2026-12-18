-- =====================================================================
-- File    : 00_setup_all_in_one.sql
-- Project : E-Commerce Sales and Inventory Management System (MySQL)
-- Purpose : ONE-CLICK SETUP. Builds the whole project in the correct order:
--             1. database          2. tables
--             3. sample data       4. views
--             5. stored procedures 6. triggers
-- How to run in MySQL Workbench:
--             File > Open SQL Script > choose this file > click the
--             lightning bolt (Execute). It takes a few seconds.
-- After this, open the files in 06_queries and 07_reports one by one
-- to explore the data.
-- It contains exactly the same code as the numbered files in folders
-- 01 to 05, joined together. Requires MySQL 8.0.16 or newer.
-- =====================================================================


-- #####################################################################
-- ## FROM: 01_schema/01_create_database.sql
-- #####################################################################

-- =====================================================================
-- File    : 01_create_database.sql
-- Project : E-Commerce Sales and Inventory Management System (MySQL)
-- Purpose : Creates a fresh database called ecommerce_db.
-- Run     : FIRST. Requires MySQL 8.0.16 or newer (CHECK constraints).
-- Note    : DROP DATABASE removes any old copy so you can re-run the
--           project from scratch as many times as you like.
-- =====================================================================

-- Remove the old database (if it exists) so we always start clean.
DROP DATABASE IF EXISTS ecommerce_db;

-- Create the database. utf8mb4 supports all characters, including the
-- rupee sign and emojis.
CREATE DATABASE ecommerce_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

-- Tell MySQL that every following statement should run inside ecommerce_db.
USE ecommerce_db;

-- Quick check: this should show 'ecommerce_db'.
SELECT DATABASE() AS current_database;

-- #####################################################################
-- ## FROM: 01_schema/02_create_tables.sql
-- #####################################################################

-- =====================================================================
-- File    : 02_create_tables.sql
-- Purpose : Creates all tables, keys, constraints and indexes.
-- Run     : SECOND (after 01_create_database.sql).
--
-- Constraint cheat sheet (explained in simple English):
--   PRIMARY KEY    -> uniquely identifies each row (like an ID card number)
--   AUTO_INCREMENT -> MySQL fills in 1, 2, 3 ... for us automatically
--   NOT NULL       -> the column can never be empty
--   UNIQUE         -> no two rows may have the same value (e.g. email)
--   CHECK          -> a rule the data must obey (e.g. price must be > 0)
--   FOREIGN KEY    -> links a row to a row in another table
--   DEFAULT        -> value used when we do not supply one
-- =====================================================================

USE ecommerce_db;

-- Drop in reverse dependency order so re-running this file never fails.
DROP TABLE IF EXISTS Inventory_Log;
DROP TABLE IF EXISTS Payments;
DROP TABLE IF EXISTS Order_Items;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Categories;
DROP TABLE IF EXISTS Customers;

-- ---------------------------------------------------------------------
-- 1. Customers : one row per registered customer.
-- ---------------------------------------------------------------------
CREATE TABLE Customers (
    customer_id        INT            NOT NULL AUTO_INCREMENT,
    first_name         VARCHAR(50)    NOT NULL,
    last_name          VARCHAR(50)    NOT NULL,
    email              VARCHAR(100)   NOT NULL,
    phone              VARCHAR(15)    NOT NULL,
    city               VARCHAR(50)    NOT NULL,
    state              VARCHAR(50)    NOT NULL,
    country            VARCHAR(50)    NOT NULL DEFAULT 'India',
    registration_date  DATE           NOT NULL,
    CONSTRAINT pk_customers        PRIMARY KEY (customer_id),
    CONSTRAINT uq_customers_email  UNIQUE (email),          -- one account per email
    CONSTRAINT uq_customers_phone  UNIQUE (phone),          -- one account per phone
    CONSTRAINT chk_customers_email CHECK (email LIKE '%_@_%._%')  -- basic email shape
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 2. Categories : groups of products (Electronics, Books, ...).
-- ---------------------------------------------------------------------
CREATE TABLE Categories (
    category_id    INT            NOT NULL AUTO_INCREMENT,
    category_name  VARCHAR(60)    NOT NULL,
    description    VARCHAR(255)   NULL,
    CONSTRAINT pk_categories       PRIMARY KEY (category_id),
    CONSTRAINT uq_category_name    UNIQUE (category_name)   -- no duplicate category names
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 3. Products : items we sell. Each product belongs to one category.
--    stock_quantity  = how many units are in the warehouse right now.
--    reorder_level   = when stock falls to this number (or lower) we
--                      should buy more. Used by the low-stock reports.
-- ---------------------------------------------------------------------
CREATE TABLE Products (
    product_id      INT             NOT NULL AUTO_INCREMENT,
    product_name    VARCHAR(120)    NOT NULL,
    sku             VARCHAR(20)     NOT NULL,                 -- stock keeping unit (internal code)
    category_id     INT             NOT NULL,
    price           DECIMAL(10,2)   NOT NULL,                 -- selling price
    cost_price      DECIMAL(10,2)   NOT NULL,                 -- what we paid the supplier
    stock_quantity  INT             NOT NULL DEFAULT 0,
    reorder_level   INT             NOT NULL DEFAULT 10,
    added_date      DATE            NOT NULL,
    is_active       TINYINT(1)      NOT NULL DEFAULT 1,       -- 1 = on sale, 0 = discontinued
    CONSTRAINT pk_products        PRIMARY KEY (product_id),
    CONSTRAINT uq_products_sku    UNIQUE (sku),
    CONSTRAINT fk_products_category FOREIGN KEY (category_id)
        REFERENCES Categories (category_id)
        ON UPDATE CASCADE          -- if a category id changes, update products too
        ON DELETE RESTRICT,        -- cannot delete a category that still has products
    CONSTRAINT chk_products_price    CHECK (price > 0),
    CONSTRAINT chk_products_cost     CHECK (cost_price >= 0 AND cost_price <= price),
    CONSTRAINT chk_products_stock    CHECK (stock_quantity >= 0),   -- stock can never go negative
    CONSTRAINT chk_products_reorder  CHECK (reorder_level >= 0),
    CONSTRAINT chk_products_active   CHECK (is_active IN (0, 1))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 4. Orders : one row per order placed by a customer.
--    total_amount is stored here so reports are quick; triggers keep it
--    correct whenever items are added to an order.
-- ---------------------------------------------------------------------
CREATE TABLE Orders (
    order_id       INT             NOT NULL AUTO_INCREMENT,
    customer_id    INT             NOT NULL,
    order_date     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status         ENUM('Pending','Processing','Shipped','Delivered','Cancelled')
                                   NOT NULL DEFAULT 'Pending',
    shipping_city  VARCHAR(50)     NOT NULL,
    total_amount   DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_orders PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id)
        REFERENCES Customers (customer_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,        -- keep order history: customers with orders cannot be deleted
    CONSTRAINT chk_orders_total CHECK (total_amount >= 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 5. Order_Items : the products inside each order (one row per product).
--    unit_price is copied from Products at the time of purchase, so old
--    orders keep their original price even if the price changes later.
--    line_total is calculated by MySQL itself (quantity x unit_price).
-- ---------------------------------------------------------------------
CREATE TABLE Order_Items (
    order_item_id  INT             NOT NULL AUTO_INCREMENT,
    order_id       INT             NOT NULL,
    product_id     INT             NOT NULL,
    quantity       INT             NOT NULL,
    unit_price     DECIMAL(10,2)   NOT NULL,
    line_total     DECIMAL(12,2)   GENERATED ALWAYS AS (quantity * unit_price) STORED,
    CONSTRAINT pk_order_items PRIMARY KEY (order_item_id),
    CONSTRAINT uq_order_product UNIQUE (order_id, product_id),   -- a product appears once per order
    CONSTRAINT fk_items_order FOREIGN KEY (order_id)
        REFERENCES Orders (order_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,         -- deleting an order also deletes its items
    CONSTRAINT fk_items_product FOREIGN KEY (product_id)
        REFERENCES Products (product_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,        -- cannot delete a product that was already sold
    CONSTRAINT chk_items_quantity CHECK (quantity > 0),
    CONSTRAINT chk_items_price    CHECK (unit_price > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 6. Payments : one payment record per order.
--    transaction_ref is NULL for Cash on Delivery (no online transaction).
-- ---------------------------------------------------------------------
CREATE TABLE Payments (
    payment_id       INT             NOT NULL AUTO_INCREMENT,
    order_id         INT             NOT NULL,
    payment_date     DATETIME        NOT NULL,
    payment_method   ENUM('Credit Card','Debit Card','UPI','Net Banking','Cash on Delivery')
                                     NOT NULL,
    amount           DECIMAL(12,2)   NOT NULL,
    payment_status   ENUM('Paid','Pending','Failed','Refunded')
                                     NOT NULL DEFAULT 'Pending',
    transaction_ref  VARCHAR(30)     NULL,
    CONSTRAINT pk_payments PRIMARY KEY (payment_id),
    CONSTRAINT uq_payments_order UNIQUE (order_id),              -- exactly one payment per order
    CONSTRAINT uq_payments_txn   UNIQUE (transaction_ref),       -- NULLs are allowed many times
    CONSTRAINT fk_payments_order FOREIGN KEY (order_id)
        REFERENCES Orders (order_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT chk_payments_amount CHECK (amount > 0)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 7. Inventory_Log (bonus table) : a history of every stock change.
--    Triggers and stored procedures write to it automatically.
-- ---------------------------------------------------------------------
CREATE TABLE Inventory_Log (
    log_id           INT            NOT NULL AUTO_INCREMENT,
    product_id       INT            NOT NULL,
    change_quantity  INT            NOT NULL,       -- negative = stock went out, positive = stock came in
    old_stock        INT            NOT NULL,
    new_stock        INT            NOT NULL,
    reason           VARCHAR(100)   NOT NULL,
    log_date         DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_inventory_log PRIMARY KEY (log_id),
    CONSTRAINT fk_log_product FOREIGN KEY (product_id)
        REFERENCES Products (product_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Indexes : make common searches faster (like an index at the back of a
-- book). Primary keys, unique keys and foreign keys already have one.
-- ---------------------------------------------------------------------
CREATE INDEX idx_orders_date     ON Orders (order_date);
CREATE INDEX idx_orders_status   ON Orders (status);
CREATE INDEX idx_products_name   ON Products (product_name);
CREATE INDEX idx_customers_city  ON Customers (city);

-- Show the tables we just created.
SHOW TABLES;

-- #####################################################################
-- ## FROM: 02_data/01_insert_categories.sql
-- #####################################################################

-- =====================================================================
-- File    : 01_insert_categories.sql
-- Purpose : Adds 8 product categories.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- INSERT adds new rows. We list the column names first, then the values.
-- category_id is AUTO_INCREMENT, so we do not supply it.
INSERT INTO Categories (category_name, description) VALUES
('Electronics', 'Headphones, speakers, TVs, smart watches and other gadgets'),
('Mobiles & Accessories', 'Smartphones, chargers, cases and power banks'),
('Home & Kitchen', 'Cookware, small appliances and everyday home items'),
('Men''s Fashion', 'Shirts, jeans, shoes and accessories for men'),
('Women''s Fashion', 'Ethnic wear, handbags, footwear and more for women'),
('Books', 'Technical, lifestyle, cooking and general interest books'),
('Sports & Fitness', 'Yoga, gym, badminton and outdoor sports equipment'),
('Beauty & Personal Care', 'Skin care, hair care, grooming and fragrances');

SELECT COUNT(*) AS categories_loaded FROM Categories;

-- #####################################################################
-- ## FROM: 02_data/02_insert_customers.sql
-- #####################################################################

-- =====================================================================
-- File    : 02_insert_customers.sql
-- Purpose : Adds 40 customers from cities across India.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- Customers 33 to 40 have never placed an order (handy for LEFT JOIN examples later).
INSERT INTO Customers (customer_id, first_name, last_name, email, phone, city, state, country, registration_date) VALUES
(1, 'Aarav', 'Sharma', 'aarav.sharma07@mail.com', '9588139986', 'Bengaluru', 'Karnataka', 'India', '2026-02-10'),
(2, 'Diya', 'Iyer', 'diya.iyer24@yahoo.in', '6309114170', 'Chennai', 'Tamil Nadu', 'India', '2026-02-26'),
(3, 'Vihaan', 'Patel', 'vihaan.patel07@yahoo.in', '8645568151', 'Ahmedabad', 'Gujarat', 'India', '2025-10-17'),
(4, 'Ananya', 'Reddy', 'ananya.reddy24@mail.com', '7729405576', 'Hyderabad', 'Telangana', 'India', '2025-02-20'),
(5, 'Arjun', 'Nair', 'arjun.nair07@gmail.com', '9689768469', 'Kochi', 'Kerala', 'India', '2025-09-07'),
(6, 'Isha', 'Gupta', 'isha.gupta@mail.com', '8208196727', 'Delhi', 'Delhi', 'India', '2025-05-02'),
(7, 'Kabir', 'Singh', 'kabir.singh@yahoo.in', '6848648876', 'Jaipur', 'Rajasthan', 'India', '2025-08-14'),
(8, 'Meera', 'Menon', 'meera.menon24@mail.com', '7002978753', 'Bengaluru', 'Karnataka', 'India', '2025-05-18'),
(9, 'Rohan', 'Joshi', 'rohan.joshi24@outlook.com', '6680457178', 'Pune', 'Maharashtra', 'India', '2025-05-17'),
(10, 'Saanvi', 'Kulkarni', 'saanvi.kulkarni@gmail.com', '6714751362', 'Mumbai', 'Maharashtra', 'India', '2025-08-23'),
(11, 'Karthik', 'Rao', 'karthik.rao07@yahoo.in', '9798193319', 'Mysuru', 'Karnataka', 'India', '2025-01-27'),
(12, 'Priya', 'Das', 'priya.das07@outlook.com', '7205997283', 'Kolkata', 'West Bengal', 'India', '2025-09-04'),
(13, 'Nikhil', 'Verma', 'nikhil.verma@outlook.com', '7162294866', 'Lucknow', 'Uttar Pradesh', 'India', '2025-11-23'),
(14, 'Kavya', 'Hegde', 'kavya.hegde24@yahoo.in', '6016105500', 'Mangaluru', 'Karnataka', 'India', '2025-09-23'),
(15, 'Rahul', 'Mehta', 'rahul.mehta07@outlook.com', '7751779922', 'Surat', 'Gujarat', 'India', '2025-11-03'),
(16, 'Sneha', 'Pillai', 'sneha.pillai@gmail.com', '6957931860', 'Thiruvananthapuram', 'Kerala', 'India', '2025-04-15'),
(17, 'Aditya', 'Kapoor', 'aditya.kapoor@mail.com', '9737028382', 'Delhi', 'Delhi', 'India', '2025-03-28'),
(18, 'Pooja', 'Naidu', 'pooja.naidu24@mail.com', '7686164252', 'Visakhapatnam', 'Andhra Pradesh', 'India', '2025-05-19'),
(19, 'Manish', 'Yadav', 'manish.yadav07@yahoo.in', '6472587718', 'Patna', 'Bihar', 'India', '2026-02-16'),
(20, 'Neha', 'Bhat', 'neha.bhat92@outlook.com', '9330175682', 'Bengaluru', 'Karnataka', 'India', '2025-01-18'),
(21, 'Siddharth', 'Malhotra', 'siddharth.malhotra@yahoo.in', '7898319489', 'Chandigarh', 'Chandigarh', 'India', '2026-01-14'),
(22, 'Lakshmi', 'Subramanian', 'lakshmi.subramanian92@outlook.com', '7821416210', 'Coimbatore', 'Tamil Nadu', 'India', '2026-01-28'),
(23, 'Varun', 'Deshmukh', 'varun.deshmukh@gmail.com', '9854914524', 'Nagpur', 'Maharashtra', 'India', '2025-05-16'),
(24, 'Ritu', 'Agarwal', 'ritu.agarwal07@yahoo.in', '6460013041', 'Indore', 'Madhya Pradesh', 'India', '2025-02-22'),
(25, 'Harsh', 'Trivedi', 'harsh.trivedi24@gmail.com', '7799065939', 'Vadodara', 'Gujarat', 'India', '2025-08-29'),
(26, 'Divya', 'Shetty', 'divya.shetty92@yahoo.in', '7846450604', 'Udupi', 'Karnataka', 'India', '2025-12-26'),
(27, 'Gaurav', 'Chauhan', 'gaurav.chauhan@outlook.com', '9465908538', 'Noida', 'Uttar Pradesh', 'India', '2025-02-02'),
(28, 'Anjali', 'Bose', 'anjali.bose@yahoo.in', '9102859406', 'Kolkata', 'West Bengal', 'India', '2025-10-28'),
(29, 'Tejas', 'Gowda', 'tejas.gowda07@mail.com', '6663632280', 'Hubballi', 'Karnataka', 'India', '2025-12-09'),
(30, 'Shreya', 'Banerjee', 'shreya.banerjee@gmail.com', '7230048764', 'Howrah', 'West Bengal', 'India', '2025-06-15'),
(31, 'Mohit', 'Saxena', 'mohit.saxena@mail.com', '8808458500', 'Bhopal', 'Madhya Pradesh', 'India', '2025-11-22'),
(32, 'Pallavi', 'Jain', 'pallavi.jain@yahoo.in', '9382653845', 'Pune', 'Maharashtra', 'India', '2026-03-21'),
(33, 'Yash', 'Thakur', 'yash.thakur24@gmail.com', '7778794326', 'Shimla', 'Himachal Pradesh', 'India', '2025-03-24'),
(34, 'Nandini', 'Rajan', 'nandini.rajan@gmail.com', '7860214584', 'Madurai', 'Tamil Nadu', 'India', '2025-03-16'),
(35, 'Ishaan', 'Bajaj', 'ishaan.bajaj@gmail.com', '8949066882', 'Gurugram', 'Haryana', 'India', '2025-09-22'),
(36, 'Tanvi', 'Kamath', 'tanvi.kamath92@yahoo.in', '8658440932', 'Belagavi', 'Karnataka', 'India', '2025-06-03'),
(37, 'Deepak', 'Chopra', 'deepak.chopra07@gmail.com', '7263097658', 'Amritsar', 'Punjab', 'India', '2025-04-02'),
(38, 'Swati', 'Mishra', 'swati.mishra92@yahoo.in', '8582201805', 'Varanasi', 'Uttar Pradesh', 'India', '2025-02-06'),
(39, 'Ramesh', 'Pandey', 'ramesh.pandey@mail.com', '8829932157', 'Ranchi', 'Jharkhand', 'India', '2025-02-28'),
(40, 'Fatima', 'Khan', 'fatima.khan92@mail.com', '7941577188', 'Hyderabad', 'Telangana', 'India', '2025-05-11');

SELECT COUNT(*) AS customers_loaded FROM Customers;

-- #####################################################################
-- ## FROM: 02_data/03_insert_products.sql
-- #####################################################################

-- =====================================================================
-- File    : 03_insert_products.sql
-- Purpose : Adds 40 products (5 per category) with prices and stock levels.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- Some products are intentionally low on stock or out of stock so that the
-- low-stock reports have something to show.
-- Products 12, 24 and 39 (and a few others) are never ordered (useful for LEFT/RIGHT JOIN examples).
INSERT INTO Products (product_id, product_name, sku, category_id, price, cost_price, stock_quantity, reorder_level, added_date, is_active) VALUES
(1, 'Wireless Bluetooth Headphones', 'SKU-01001', 1, 2499.00, 1500.00, 85, 15, '2025-04-28', 1),
(2, '43-inch 4K Smart LED TV', 'SKU-01002', 1, 28999.00, 21500.00, 4, 5, '2025-03-16', 1),
(3, 'Portable Bluetooth Speaker', 'SKU-01003', 1, 1799.00, 1100.00, 60, 12, '2025-02-14', 1),
(4, 'Smart Watch Fitness Tracker', 'SKU-01004', 1, 3499.00, 2200.00, 0, 10, '2025-01-11', 1),
(5, 'Wireless Gaming Mouse', 'SKU-01005', 1, 899.00, 520.00, 120, 20, '2025-01-09', 1),
(6, '5G Smartphone 128GB', 'SKU-02006', 2, 17999.00, 14200.00, 8, 10, '2025-04-10', 1),
(7, '33W Fast Charger with Cable', 'SKU-02007', 2, 799.00, 430.00, 210, 30, '2025-01-12', 1),
(8, 'Shockproof Phone Case', 'SKU-02008', 2, 399.00, 150.00, 300, 40, '2025-04-14', 1),
(9, 'Power Bank 20000mAh', 'SKU-02009', 2, 1599.00, 980.00, 75, 15, '2025-03-05', 1),
(10, 'Tempered Glass Screen Guard', 'SKU-02010', 2, 249.00, 70.00, 400, 50, '2025-04-10', 1),
(11, 'Non-Stick Cookware Set (3 pcs)', 'SKU-03011', 3, 1899.00, 1150.00, 45, 10, '2025-02-09', 1),
(12, 'Electric Kettle 1.5L', 'SKU-03012', 3, 999.00, 580.00, 90, 15, '2025-02-03', 1),
(13, 'Air Fryer 4L', 'SKU-03013', 3, 5999.00, 4100.00, 6, 10, '2025-04-07', 1),
(14, 'Mixer Grinder 750W', 'SKU-03014', 3, 3299.00, 2250.00, 38, 10, '2025-03-26', 1),
(15, 'Vacuum Insulated Water Bottle 1L', 'SKU-03015', 3, 699.00, 360.00, 150, 25, '2025-01-29', 1),
(16, 'Cotton Casual Shirt', 'SKU-04016', 4, 1199.00, 600.00, 140, 25, '2025-01-22', 1),
(17, 'Slim Fit Denim Jeans', 'SKU-04017', 4, 1799.00, 980.00, 110, 20, '2025-02-11', 1),
(18, 'Running Shoes', 'SKU-04018', 4, 2999.00, 1700.00, 55, 12, '2025-02-25', 1),
(19, 'Leather Wallet', 'SKU-04019', 4, 799.00, 380.00, 95, 15, '2025-03-06', 1),
(20, 'Formal Trousers', 'SKU-04020', 4, 1499.00, 820.00, 70, 15, '2025-03-13', 1),
(21, 'Cotton Kurti', 'SKU-05021', 5, 999.00, 480.00, 160, 25, '2025-02-12', 1),
(22, 'Silk Saree', 'SKU-05022', 5, 4999.00, 3300.00, 3, 8, '2025-02-11', 1),
(23, 'Women''s Handbag', 'SKU-05023', 5, 1899.00, 1050.00, 48, 10, '2025-04-27', 1),
(24, 'Palazzo Pants', 'SKU-05024', 5, 699.00, 320.00, 130, 20, '2025-04-25', 1),
(25, 'Casual Sneakers for Women', 'SKU-05025', 5, 2299.00, 1350.00, 62, 12, '2025-04-03', 1),
(26, 'The Complete SQL Handbook', 'SKU-06026', 6, 599.00, 280.00, 180, 25, '2025-03-26', 1),
(27, 'Data Structures Made Easy', 'SKU-06027', 6, 749.00, 360.00, 95, 15, '2025-04-20', 1),
(28, 'Mindful Productivity Guide', 'SKU-06028', 6, 399.00, 170.00, 210, 30, '2025-03-05', 1),
(29, 'Indian Cooking Basics', 'SKU-06029', 6, 499.00, 220.00, 125, 20, '2025-02-21', 1),
(30, 'World History Illustrated', 'SKU-06030', 6, 899.00, 450.00, 64, 12, '2025-02-10', 1),
(31, 'Yoga Mat 6mm', 'SKU-07031', 7, 699.00, 340.00, 140, 20, '2025-01-23', 1),
(32, 'Adjustable Dumbbell Set 10kg', 'SKU-07032', 7, 2499.00, 1500.00, 9, 10, '2025-01-26', 1),
(33, 'Badminton Racket Pair', 'SKU-07033', 7, 1599.00, 900.00, 58, 12, '2025-04-14', 1),
(34, 'Football Size 5', 'SKU-07034', 7, 899.00, 480.00, 12, 15, '2025-03-01', 1),
(35, 'Resistance Bands Set', 'SKU-07035', 7, 599.00, 260.00, 170, 25, '2025-01-29', 1),
(36, 'Vitamin C Face Serum', 'SKU-08036', 8, 699.00, 310.00, 115, 20, '2025-04-21', 1),
(37, 'Herbal Shampoo 500ml', 'SKU-08037', 8, 449.00, 200.00, 220, 35, '2025-03-30', 1),
(38, 'Sunscreen SPF 50', 'SKU-08038', 8, 399.00, 170.00, 5, 20, '2025-04-28', 1),
(39, 'Electric Beard Trimmer', 'SKU-08039', 8, 1499.00, 820.00, 72, 15, '2025-02-14', 1),
(40, 'Perfume 100ml', 'SKU-08040', 8, 1299.00, 640.00, 66, 12, '2025-04-08', 1);

SELECT COUNT(*) AS products_loaded FROM Products;

-- #####################################################################
-- ## FROM: 02_data/04_insert_orders.sql
-- #####################################################################

-- =====================================================================
-- File    : 04_insert_orders.sql
-- Purpose : Adds 60 orders placed between January and December 2026.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- total_amount already equals the sum of each order's items (see 05_insert_order_items.sql).
-- Orders older than a few weeks are Delivered or Cancelled; recent ones are still in progress.
INSERT INTO Orders (order_id, customer_id, order_date, status, shipping_city, total_amount) VALUES
(1, 13, '2026-01-11 14:02:11', 'Delivered', 'Lucknow', 5495.00),
(2, 20, '2026-01-18 18:42:21', 'Delivered', 'Bengaluru', 29898.00),
(3, 29, '2026-01-20 19:32:14', 'Delivered', 'Hubballi', 11094.00),
(4, 3, '2026-02-11 13:20:38', 'Delivered', 'Ahmedabad', 2299.00),
(5, 10, '2026-02-11 21:16:02', 'Delivered', 'Mumbai', 20998.00),
(6, 9, '2026-02-16 12:31:56', 'Delivered', 'Pune', 21297.00),
(7, 16, '2026-02-21 15:08:01', 'Delivered', 'Thiruvananthapuram', 4098.00),
(8, 5, '2026-03-12 12:32:53', 'Delivered', 'Kochi', 2999.00),
(9, 2, '2026-03-16 20:23:16', 'Delivered', 'Chennai', 7944.00),
(10, 19, '2026-03-24 14:19:13', 'Delivered', 'Patna', 7297.00),
(11, 30, '2026-03-27 20:29:12', 'Delivered', 'Howrah', 29898.00),
(12, 11, '2026-04-16 17:05:54', 'Delivered', 'Mysuru', 699.00),
(13, 6, '2026-04-18 20:54:19', 'Delivered', 'Delhi', 699.00),
(14, 5, '2026-04-19 08:52:26', 'Delivered', 'Kochi', 1899.00),
(15, 2, '2026-04-21 18:32:43', 'Delivered', 'Chennai', 13395.00),
(16, 24, '2026-04-28 09:46:46', 'Delivered', 'Indore', 1596.00),
(17, 18, '2026-05-09 21:33:33', 'Delivered', 'Visakhapatnam', 11693.00),
(18, 32, '2026-05-12 10:04:35', 'Delivered', 'Pune', 1799.00),
(19, 27, '2026-05-16 13:42:21', 'Delivered', 'Noida', 1597.00),
(20, 9, '2026-05-17 16:38:20', 'Delivered', 'Pune', 1799.00),
(21, 2, '2026-05-28 14:40:06', 'Delivered', 'Chennai', 1799.00),
(22, 15, '2026-05-28 20:11:48', 'Delivered', 'Surat', 53895.00),
(23, 7, '2026-06-09 20:55:45', 'Delivered', 'Jaipur', 10998.00),
(24, 20, '2026-06-15 11:13:27', 'Delivered', 'Bengaluru', 3198.00),
(25, 11, '2026-06-17 11:50:55', 'Cancelled', 'Mysuru', 2247.00),
(26, 14, '2026-06-17 21:33:08', 'Delivered', 'Mangaluru', 449.00),
(27, 6, '2026-06-30 17:13:01', 'Cancelled', 'Delhi', 5197.00),
(28, 2, '2026-07-16 10:35:43', 'Delivered', 'Chennai', 1599.00),
(29, 21, '2026-07-21 14:34:39', 'Delivered', 'Chandigarh', 1997.00),
(30, 8, '2026-07-24 16:12:09', 'Cancelled', 'Bengaluru', 1798.00),
(31, 25, '2026-07-27 21:20:23', 'Delivered', 'Vadodara', 2098.00),
(32, 3, '2026-08-02 12:50:19', 'Delivered', 'Ahmedabad', 2998.00),
(33, 7, '2026-08-02 20:42:55', 'Delivered', 'Jaipur', 799.00),
(34, 20, '2026-08-20 16:45:09', 'Delivered', 'Bengaluru', 399.00),
(35, 15, '2026-08-24 10:08:51', 'Delivered', 'Surat', 699.00),
(36, 31, '2026-08-27 20:42:36', 'Delivered', 'Bhopal', 3798.00),
(37, 27, '2026-09-02 20:11:43', 'Delivered', 'Noida', 8996.00),
(38, 13, '2026-09-05 14:41:39', 'Delivered', 'Lucknow', 5295.00),
(39, 9, '2026-09-15 10:11:44', 'Delivered', 'Pune', 4844.00),
(40, 17, '2026-09-16 22:34:01', 'Delivered', 'Delhi', 1899.00),
(41, 8, '2026-09-18 19:22:08', 'Delivered', 'Bengaluru', 399.00),
(42, 18, '2026-09-27 10:08:17', 'Delivered', 'Visakhapatnam', 15996.00),
(43, 1, '2026-10-02 09:22:37', 'Delivered', 'Bengaluru', 5696.00),
(44, 12, '2026-10-10 11:32:23', 'Cancelled', 'Kolkata', 249.00),
(45, 26, '2026-10-17 08:30:00', 'Delivered', 'Udupi', 20497.00),
(46, 4, '2026-10-22 19:26:09', 'Delivered', 'Hyderabad', 3196.00),
(47, 22, '2026-10-28 19:44:52', 'Delivered', 'Coimbatore', 2498.00),
(48, 22, '2026-10-29 13:09:45', 'Delivered', 'Coimbatore', 1798.00),
(49, 23, '2026-10-29 16:05:29', 'Delivered', 'Nagpur', 19298.00),
(50, 28, '2026-11-01 10:32:12', 'Delivered', 'Kolkata', 699.00),
(51, 14, '2026-11-22 14:12:53', 'Delivered', 'Mangaluru', 3996.00),
(52, 8, '2026-11-22 15:13:23', 'Delivered', 'Bengaluru', 699.00),
(53, 20, '2026-11-27 10:15:14', 'Delivered', 'Bengaluru', 3299.00),
(54, 31, '2026-11-27 12:21:48', 'Delivered', 'Bhopal', 1298.00),
(55, 6, '2026-11-28 21:05:27', 'Shipped', 'Delhi', 2797.00),
(56, 8, '2026-12-03 16:55:27', 'Pending', 'Bengaluru', 1098.00),
(57, 6, '2026-12-06 19:13:19', 'Shipped', 'Delhi', 1899.00),
(58, 1, '2026-12-09 17:30:05', 'Processing', 'Bengaluru', 699.00),
(59, 22, '2026-12-11 19:28:59', 'Processing', 'Coimbatore', 6293.00),
(60, 16, '2026-12-12 14:29:54', 'Pending', 'Thiruvananthapuram', 5694.00);

SELECT COUNT(*) AS orders_loaded FROM Orders;

-- #####################################################################
-- ## FROM: 02_data/05_insert_order_items.sql
-- #####################################################################

-- =====================================================================
-- File    : 05_insert_order_items.sql
-- Purpose : Adds 110 order lines (products inside the orders).
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- line_total is a generated column, so MySQL calculates it for us.
INSERT INTO Order_Items (order_item_id, order_id, product_id, quantity, unit_price) VALUES
(1, 1, 15, 2, 699.00),
(2, 1, 14, 1, 3299.00),
(3, 1, 8, 2, 399.00),
(4, 2, 30, 1, 899.00),
(5, 2, 2, 1, 28999.00),
(6, 3, 28, 1, 399.00),
(7, 3, 1, 3, 2499.00),
(8, 3, 33, 2, 1599.00),
(9, 4, 25, 1, 2299.00),
(10, 5, 18, 1, 2999.00),
(11, 5, 6, 1, 17999.00),
(12, 6, 20, 1, 1499.00),
(13, 6, 3, 1, 1799.00),
(14, 6, 6, 1, 17999.00),
(15, 7, 32, 1, 2499.00),
(16, 7, 33, 1, 1599.00),
(17, 8, 18, 1, 2999.00),
(18, 9, 23, 3, 1899.00),
(19, 9, 10, 1, 249.00),
(20, 9, 21, 2, 999.00),
(21, 10, 22, 1, 4999.00),
(22, 10, 29, 1, 499.00),
(23, 10, 3, 1, 1799.00),
(24, 11, 2, 1, 28999.00),
(25, 11, 34, 1, 899.00),
(26, 12, 36, 1, 699.00),
(27, 13, 36, 1, 699.00),
(28, 14, 11, 1, 1899.00),
(29, 15, 17, 2, 1799.00),
(30, 15, 14, 1, 3299.00),
(31, 15, 4, 1, 3499.00),
(32, 15, 18, 1, 2999.00),
(33, 16, 38, 3, 399.00),
(34, 16, 8, 1, 399.00),
(35, 17, 35, 2, 599.00),
(36, 17, 3, 4, 1799.00),
(37, 17, 14, 1, 3299.00),
(38, 18, 3, 1, 1799.00),
(39, 19, 36, 1, 699.00),
(40, 19, 37, 2, 449.00),
(41, 20, 3, 1, 1799.00),
(42, 21, 17, 1, 1799.00),
(43, 22, 11, 1, 1899.00),
(44, 22, 32, 2, 2499.00),
(45, 22, 6, 1, 17999.00),
(46, 22, 2, 1, 28999.00),
(47, 23, 22, 1, 4999.00),
(48, 23, 13, 1, 5999.00),
(49, 24, 40, 1, 1299.00),
(50, 24, 23, 1, 1899.00),
(51, 25, 27, 3, 749.00),
(52, 26, 37, 1, 449.00),
(53, 27, 17, 2, 1799.00),
(54, 27, 33, 1, 1599.00),
(55, 28, 9, 1, 1599.00),
(56, 29, 20, 1, 1499.00),
(57, 29, 10, 2, 249.00),
(58, 30, 5, 2, 899.00),
(59, 31, 29, 1, 499.00),
(60, 31, 33, 1, 1599.00),
(61, 32, 20, 2, 1499.00),
(62, 33, 7, 1, 799.00),
(63, 34, 38, 1, 399.00),
(64, 35, 31, 1, 699.00),
(65, 36, 11, 2, 1899.00),
(66, 37, 4, 2, 3499.00),
(67, 37, 21, 2, 999.00),
(68, 38, 37, 2, 449.00),
(69, 38, 35, 1, 599.00),
(70, 38, 20, 1, 1499.00),
(71, 38, 25, 1, 2299.00),
(72, 39, 17, 1, 1799.00),
(73, 39, 38, 2, 399.00),
(74, 39, 27, 3, 749.00),
(75, 40, 11, 1, 1899.00),
(76, 41, 28, 1, 399.00),
(77, 42, 22, 3, 4999.00),
(78, 42, 21, 1, 999.00),
(79, 43, 7, 3, 799.00),
(80, 43, 14, 1, 3299.00),
(81, 44, 10, 1, 249.00),
(82, 45, 30, 1, 899.00),
(83, 45, 9, 1, 1599.00),
(84, 45, 6, 1, 17999.00),
(85, 46, 7, 4, 799.00),
(86, 47, 36, 1, 699.00),
(87, 47, 17, 1, 1799.00),
(88, 48, 30, 2, 899.00),
(89, 49, 6, 1, 17999.00),
(90, 49, 40, 1, 1299.00),
(91, 50, 36, 1, 699.00),
(92, 51, 20, 2, 1499.00),
(93, 51, 29, 2, 499.00),
(94, 52, 36, 1, 699.00),
(95, 53, 14, 1, 3299.00),
(96, 54, 28, 1, 399.00),
(97, 54, 30, 1, 899.00),
(98, 55, 40, 1, 1299.00),
(99, 55, 27, 2, 749.00),
(100, 56, 26, 1, 599.00),
(101, 56, 29, 1, 499.00),
(102, 57, 23, 1, 1899.00),
(103, 58, 15, 1, 699.00),
(104, 59, 37, 2, 449.00),
(105, 59, 32, 1, 2499.00),
(106, 59, 7, 1, 799.00),
(107, 59, 36, 3, 699.00),
(108, 60, 5, 1, 899.00),
(109, 60, 27, 4, 749.00),
(110, 60, 3, 1, 1799.00);

SELECT COUNT(*) AS order_items_loaded FROM Order_Items;

-- #####################################################################
-- ## FROM: 02_data/06_insert_payments.sql
-- #####################################################################

-- =====================================================================
-- File    : 06_insert_payments.sql
-- Purpose : Adds 60 payments, one for every order.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- Cash on Delivery payments have no transaction reference (NULL).
-- Cancelled orders are either Refunded or Failed; recent unpaid orders are Pending.
INSERT INTO Payments (payment_id, order_id, payment_date, payment_method, amount, payment_status, transaction_ref) VALUES
(1, 1, '2026-01-11 14:09:11', 'UPI', 5495.00, 'Paid', 'TXN482100663'),
(2, 2, '2026-01-18 18:51:21', 'Debit Card', 29898.00, 'Paid', 'TXN482100964'),
(3, 3, '2026-01-20 19:37:14', 'UPI', 11094.00, 'Paid', 'TXN482101544'),
(4, 4, '2026-02-11 13:43:38', 'Credit Card', 2299.00, 'Paid', 'TXN482102237'),
(5, 5, '2026-02-11 21:33:02', 'Credit Card', 20998.00, 'Paid', 'TXN482102344'),
(6, 6, '2026-02-16 12:52:56', 'Credit Card', 21297.00, 'Paid', 'TXN482103170'),
(7, 7, '2026-02-21 15:21:01', 'UPI', 4098.00, 'Paid', 'TXN482103271'),
(8, 8, '2026-03-15 14:32:53', 'Cash on Delivery', 2999.00, 'Paid', NULL),
(9, 9, '2026-03-16 20:31:16', 'UPI', 7944.00, 'Paid', 'TXN482103804'),
(10, 10, '2026-03-24 14:38:13', 'Credit Card', 7297.00, 'Paid', 'TXN482104201'),
(11, 11, '2026-03-27 20:34:12', 'Credit Card', 29898.00, 'Paid', 'TXN482104509'),
(12, 12, '2026-04-19 19:05:54', 'Cash on Delivery', 699.00, 'Paid', NULL),
(13, 13, '2026-04-18 21:01:19', 'Credit Card', 699.00, 'Paid', 'TXN482105116'),
(14, 14, '2026-04-19 09:06:26', 'Net Banking', 1899.00, 'Paid', 'TXN482105533'),
(15, 15, '2026-04-25 20:32:43', 'Cash on Delivery', 13395.00, 'Paid', NULL),
(16, 16, '2026-05-04 11:46:46', 'Cash on Delivery', 1596.00, 'Paid', NULL),
(17, 17, '2026-05-09 21:42:33', 'Debit Card', 11693.00, 'Paid', 'TXN482105749'),
(18, 18, '2026-05-16 12:04:35', 'Cash on Delivery', 1799.00, 'Paid', NULL),
(19, 19, '2026-05-16 13:55:21', 'UPI', 1597.00, 'Paid', 'TXN482106231'),
(20, 20, '2026-05-17 17:00:20', 'UPI', 1799.00, 'Paid', 'TXN482106875'),
(21, 21, '2026-05-28 14:53:06', 'Debit Card', 1799.00, 'Paid', 'TXN482107167'),
(22, 22, '2026-05-28 20:27:48', 'Net Banking', 53895.00, 'Paid', 'TXN482108065'),
(23, 23, '2026-06-09 21:18:45', 'UPI', 10998.00, 'Paid', 'TXN482108581'),
(24, 24, '2026-06-15 11:34:27', 'Credit Card', 3198.00, 'Paid', 'TXN482108846'),
(25, 25, '2026-06-17 12:09:55', 'Credit Card', 2247.00, 'Refunded', 'TXN482109036'),
(26, 26, '2026-06-23 23:33:08', 'Cash on Delivery', 449.00, 'Paid', NULL),
(27, 27, '2026-06-30 17:29:01', 'Cash on Delivery', 5197.00, 'Failed', NULL),
(28, 28, '2026-07-16 10:44:43', 'UPI', 1599.00, 'Paid', 'TXN482109063'),
(29, 29, '2026-07-21 14:42:39', 'UPI', 1997.00, 'Paid', 'TXN482109921'),
(30, 30, '2026-07-24 16:22:09', 'Credit Card', 1798.00, 'Refunded', 'TXN482110184'),
(31, 31, '2026-07-27 21:21:23', 'Debit Card', 2098.00, 'Paid', 'TXN482110400'),
(32, 32, '2026-08-02 13:13:19', 'Credit Card', 2998.00, 'Paid', 'TXN482111087'),
(33, 33, '2026-08-02 21:00:55', 'UPI', 799.00, 'Paid', 'TXN482111498'),
(34, 34, '2026-08-25 18:45:09', 'Cash on Delivery', 399.00, 'Paid', NULL),
(35, 35, '2026-08-24 10:28:51', 'UPI', 699.00, 'Paid', 'TXN482112349'),
(36, 36, '2026-08-27 20:55:36', 'UPI', 3798.00, 'Paid', 'TXN482113007'),
(37, 37, '2026-09-02 20:25:43', 'Credit Card', 8996.00, 'Paid', 'TXN482113245'),
(38, 38, '2026-09-05 15:01:39', 'Credit Card', 5295.00, 'Paid', 'TXN482113624'),
(39, 39, '2026-09-15 10:27:44', 'UPI', 4844.00, 'Paid', 'TXN482114263'),
(40, 40, '2026-09-16 22:37:01', 'UPI', 1899.00, 'Paid', 'TXN482114373'),
(41, 41, '2026-09-18 19:43:08', 'Debit Card', 399.00, 'Paid', 'TXN482114480'),
(42, 42, '2026-09-27 10:13:17', 'UPI', 15996.00, 'Paid', 'TXN482114958'),
(43, 43, '2026-10-02 09:26:37', 'Credit Card', 5696.00, 'Paid', 'TXN482115053'),
(44, 44, '2026-10-10 11:50:23', 'Cash on Delivery', 249.00, 'Failed', NULL),
(45, 45, '2026-10-17 08:45:00', 'Credit Card', 20497.00, 'Paid', 'TXN482115546'),
(46, 46, '2026-10-22 19:29:09', 'Credit Card', 3196.00, 'Paid', 'TXN482115814'),
(47, 47, '2026-11-02 21:44:52', 'Cash on Delivery', 2498.00, 'Paid', NULL),
(48, 48, '2026-10-29 13:34:45', 'UPI', 1798.00, 'Paid', 'TXN482115898'),
(49, 49, '2026-10-29 16:24:29', 'Debit Card', 19298.00, 'Paid', 'TXN482116223'),
(50, 50, '2026-11-01 10:52:12', 'UPI', 699.00, 'Paid', 'TXN482116487'),
(51, 51, '2026-11-28 16:12:53', 'Cash on Delivery', 3996.00, 'Paid', NULL),
(52, 52, '2026-11-22 15:33:23', 'UPI', 699.00, 'Paid', 'TXN482116746'),
(53, 53, '2026-11-27 10:36:14', 'UPI', 3299.00, 'Paid', 'TXN482116878'),
(54, 54, '2026-12-03 14:21:48', 'Cash on Delivery', 1298.00, 'Paid', NULL),
(55, 55, '2026-11-28 21:14:27', 'Debit Card', 2797.00, 'Paid', 'TXN482117686'),
(56, 56, '2026-12-03 17:13:27', 'UPI', 1098.00, 'Pending', 'TXN482118505'),
(57, 57, '2026-12-06 19:36:19', 'UPI', 1899.00, 'Paid', 'TXN482118775'),
(58, 58, '2026-12-09 17:53:05', 'UPI', 699.00, 'Paid', 'TXN482119157'),
(59, 59, '2026-12-11 19:31:59', 'UPI', 6293.00, 'Paid', 'TXN482119271'),
(60, 60, '2026-12-12 14:39:54', 'Debit Card', 5694.00, 'Pending', 'TXN482119696');

SELECT COUNT(*) AS payments_loaded FROM Payments;

-- #####################################################################
-- ## FROM: 02_data/07_verify_data.sql
-- #####################################################################

-- =====================================================================
-- File    : 07_verify_data.sql
-- Purpose : Checks that all sample data loaded correctly.
-- Run     : After 02_create_tables.sql, in the order of the file numbers.
-- =====================================================================

USE ecommerce_db;

-- Row count of every table. Expected: 8, 40, 40, 60, 110, 60.
SELECT 'Categories'  AS table_name, COUNT(*) AS total_rows FROM Categories
UNION ALL SELECT 'Customers',   COUNT(*) FROM Customers
UNION ALL SELECT 'Products',    COUNT(*) FROM Products
UNION ALL SELECT 'Orders',      COUNT(*) FROM Orders
UNION ALL SELECT 'Order_Items', COUNT(*) FROM Order_Items
UNION ALL SELECT 'Payments',    COUNT(*) FROM Payments;

-- Consistency check: every order's stored total must equal the sum of its items.
-- This should return ZERO rows. Any row shown here would mean a mismatch.
SELECT o.order_id, o.total_amount, SUM(oi.line_total) AS items_total
FROM Orders AS o
INNER JOIN Order_Items AS oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.total_amount
HAVING o.total_amount <> SUM(oi.line_total);

-- Consistency check: every payment amount must equal its order total. Should return ZERO rows.
SELECT p.payment_id, p.amount, o.total_amount
FROM Payments AS p
INNER JOIN Orders AS o ON o.order_id = p.order_id
WHERE p.amount <> o.total_amount;

-- #####################################################################
-- ## FROM: 03_views/01_create_views.sql
-- #####################################################################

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

-- #####################################################################
-- ## FROM: 04_stored_procedures/01_create_procedures.sql
-- #####################################################################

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

-- #####################################################################
-- ## FROM: 05_triggers/01_create_triggers.sql
-- #####################################################################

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

SHOW DATABASES;

USE ecommerce_db;

SHOW TABLES;


SELECT * FROM products;

SELECT * FROM orders;
