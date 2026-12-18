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
