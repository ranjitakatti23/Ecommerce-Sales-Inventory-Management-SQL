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
