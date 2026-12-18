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
