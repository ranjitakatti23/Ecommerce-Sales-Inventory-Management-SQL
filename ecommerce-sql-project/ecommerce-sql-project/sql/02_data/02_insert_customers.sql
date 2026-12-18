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
