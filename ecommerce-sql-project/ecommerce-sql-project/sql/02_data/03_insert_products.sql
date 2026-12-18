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
