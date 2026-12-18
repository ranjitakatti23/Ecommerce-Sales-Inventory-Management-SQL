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
